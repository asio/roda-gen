# frozen_string_literal: true

require 'net/http'
require 'open3'
require 'uri'
require 'yaml'

# Asserts the automatable parts of CHECKLIST.md against the project that
# rake smoke generated, set up and booted. SMOKE_DIR and SMOKE_URL come
# from the rake task; specs run in order and fail fast, an early failure
# invalidates everything after it just like the manual checklist.
RSpec.describe 'smoke', order: :defined do # rubocop:disable RSpec/DescribeClass
  def dir  = ENV.fetch('SMOKE_DIR')
  def app  = File.basename(dir)
  def dev_db = "#{app}_development"

  def get(path, headers = {})
    uri = URI("#{ENV.fetch('SMOKE_URL')}#{path}")
    req = Net::HTTP::Get.new(uri)
    headers.each { |k, v| req[k] = v }
    Net::HTTP.start(uri.hostname, uri.port) { |http| http.request(req) }
  end

  def sql(db, query, as: nil)
    url = as ? settings.dig('database', as) : db
    out, status = Open3.capture2e('psql', '-X', '-Atc', query, url || db)
    [out.strip, status]
  end

  def settings
    @settings ||= YAML.safe_load_file(File.join(dir, 'config/settings/development.local.yml'))
  end

  # The app's own bundle, not roda-gen's, see the note in rakelib/smoke.rake.
  def run_in_app(*cmd, env: {})
    Bundler.with_unbundled_env { Open3.capture2e(env, *cmd, chdir: dir) }
  end

  describe 'generated tree' do
    it 'wrote both local settings files without placeholders' do
      %w[development test].each do |env|
        content = File.read(File.join(dir, "config/settings/#{env}.local.yml"))
        expect(content).not_to include('replace_me_')
      end
    end

    it 'compiled the CSS with class detection working' do
      css = File.read(File.join(dir, 'assets/stylesheets/.compiled/app.css'))
      # .navbar only appears when the explicit @source dirs were scanned,
      # a broken source list would still build but drop every component
      expect(css).to include('.navbar')
    end

    it 'wrote every deploy file' do
      %W[
        deploy/Caddyfile deploy/logrotate/#{app}-caddy deploy/systemd/#{app}.service
        deploy/systemd/#{app}-audit-partition.service deploy/systemd/#{app}-audit-partition.timer
        deploy/systemd/#{app}-shrine-cleanup.service deploy/systemd/#{app}-shrine-cleanup.timer
        deploy/systemd/#{app}-push-sender.service deploy/systemd/#{app}-gdpr-worker.service
      ].each { |path| expect(File).to exist(File.join(dir, path)) }
    end

    it 'rendered the README fully, sections in order' do
      readme = File.read(File.join(dir, 'README.md'))
      expect(readme).not_to include('<%%')
      sections = readme.scan(/^## (.+)$/).flatten
      expect(sections).to eq(['Quickstart', 'Stack', 'Project layout', 'Running', 'Database',
                              'Web push', 'Flags and A/B tests', 'GDPR', 'Uploads and protected serving',
                              'Authentication and authorization', 'UI and styling',
                              'Asset bundles and consent', 'Tests', 'Code quality', 'Deployment',
                              'Plugins reference', 'Settings'])
    end
  end

  describe 'bin/setup guard' do
    it 'refuses RACK_ENV=production with the dev-only message and exit 0' do
      out, status = run_in_app('./bin/setup', env: { 'RACK_ENV' => 'production' })
      expect(status.exitstatus).to eq(0)
      expect(out).to include('development-onboarding')
    end
  end

  describe 'seeds' do
    # The expected count is the seed file itself, never a hardcoded number:
    # CSV rows minus header, or top-level YAML entries.
    {
      'countries' => '01_countries.csv',
      'currencies' => '01_currencies.csv',
      'languages' => '01_languages.csv',
      'country_calling_codes' => '02_country_calling_codes.csv',
      'country_exit_codes' => '02_country_exit_codes.csv',
      'country_languages' => '02_country_languages.csv',
      'country_time_zones' => '02_country_time_zones.csv',
      'setting_system_defaults' => '03_setting_system_defaults.yml'
    }.each do |table, seed|
      it "seeded #{table} to match #{seed}" do
        path = File.join(dir, 'db/seeds', seed)
        expected = if seed.end_with?('.yml')
                     YAML.safe_load_file(path).length
                   else
                     File.readlines(path).count { |l| !l.strip.empty? } - 1
                   end
        count, = sql(dev_db, "SELECT count(*) FROM #{table}")
        expect(count.to_i).to eq(expected)
      end
    end
  end

  describe 'RBAC and audit, database level' do
    it 'created the admin and user roles with 7 privileges, all on admin' do
      roles, = sql(dev_db, 'SELECT role FROM roles ORDER BY role')
      expect(roles.split).to eq(%w[admin user])
      privileges, = sql(dev_db, 'SELECT count(*) FROM privileges')
      expect(privileges.to_i).to eq(7)
      admin, = sql(dev_db, "SELECT count(*) FROM role_privileges WHERE role_id = 'admin'")
      expect(admin.to_i).to eq(7)
    end

    it 'resolves models in the console boot path' do
      # The REPL and daemons boot outside rack-unreloader; models must
      # load explicitly there (config/console.rb, bin daemons)
      out, status = run_in_app('bundle', 'exec', 'ruby', '-I.', '-rconfig/console', '-e', 'Account; AuditLog; Role')
      expect(status).to be_success, out
    end

    it 'adds the next audit partition idempotently' do
      out, status = run_in_app('bundle', 'exec', 'rake', 'audit:add_next[1]')
      expect(status).to be_success, out
      expect(out).to include('Ensured partition')
    end
  end

  describe 'heartbeat and static' do
    %w[/heartbeat/live /heartbeat/db /heartbeat/redis].each do |path|
      it "#{path} answers 200 ok" do
        res = get(path)
        expect(res.code).to eq('200')
        expect(res.body).to include('ok')
      end
    end

    it '/heartbeat combines db and redis' do
      res = get('/heartbeat')
      expect(res.code).to eq('200')
      expect(res.body).to include('"db":"ok"').and include('"redis":"ok"')
    end

    %w[/favicon.svg /favicon.ico /apple-touch-icon.png /manifest.webmanifest].each do |path|
      it "#{path} answers 200" do
        expect(get(path).code).to eq('200')
      end
    end

    it 'robots.txt disallows the consent routes' do
      body = get('/robots.txt').body
      expect(body).to include('Disallow: /consent').and include('Disallow: /consent/withdraw')
    end
  end

  describe 'internationalization' do
    it 'redirects / to /en' do
      res = get('/')
      expect(res.code).to eq('302')
      expect(res['location']).to end_with('/en')
    end

    it 'redirects a Swedish Accept-Language visit to /sv' do
      res = get('/', 'Accept-Language' => 'sv')
      expect(res['location']).to end_with('/sv')
    end

    it 'renders the Swedish login page in Swedish' do
      expect(get('/sv/account/login').body).to include('Logga in')
    end
  end

  describe 'boot log hygiene' do
    it 'booted without library or configuration warnings' do
      log = File.read(File.join(dir, 'tmp', 'smoke_puma.log'))
      expect(log).not_to match(/VIPS-WARNING|configuration method was not used|json_parser plugin/)
    end
  end

  describe 'security headers' do
    it 'sends the app CSP with script-src self and no nonce' do
      csp = get('/en').fetch('content-security-policy')
      expect(csp).to include("script-src 'self'")
      expect(csp).not_to include('nonce')
    end
  end

  describe 'database isolation' do
    it 'lets the web role read but not reach secrets or DDL' do
      ok, status = sql(nil, 'SELECT count(*) FROM accounts', as: 'url')
      expect(status).to be_success, ok
      denied, = sql(nil, 'SELECT * FROM rodauth_secrets.account_password_hashes', as: 'url')
      expect(denied).to include('permission denied')
      ddl, = sql(nil, 'CREATE TABLE smoke_denied(id int)', as: 'url')
      expect(ddl).to include('permission denied')
    end

    it 'lets the app role do DDL' do
      out, status = sql(nil, 'CREATE TABLE smoke_ok(id int); DROP TABLE smoke_ok', as: 'app_url')
      expect(status).to be_success, out
    end
  end

  describe 'deploy:check' do
    it 'fails only on SMTP in a fresh dev project' do
      out, status = run_in_app('bundle', 'exec', 'rake', 'deploy:check')
      expect(status).not_to be_success
      expect(out).to match(/smtp/i)
    end
  end

  describe 'push_sender daemon' do
    it 'listens, hears a NOTIFY, and stops clean on INT' do
      log = File.join(dir, 'tmp', 'smoke_push.log')
      pid = Bundler.with_unbundled_env { Process.spawn('./bin/push_sender', chdir: dir, %i[out err] => log) }
      sleep 3
      sql(dev_db, "NOTIFY send_push, '1'")
      sleep 3
      Process.kill('INT', pid)
      _, status = Process.wait2(pid)
      output = File.read(log)
      expect(output).to match(/send_push|listen/i)
      expect(status.exitstatus).to eq(0), output
    end
  end

  describe 'generated test suite', if: ENV.fetch('SMOKE_FULL', nil) do
    it 'rake test:all is green' do
      out, status = run_in_app('bundle', 'exec', 'rake', 'test:all')
      expect(status).to be_success, out.split("\n").last(30).join("\n")
    end
  end
end
