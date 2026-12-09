# frozen_string_literal: true

require 'spec_helper'
require 'fileutils'
require 'tmpdir'

RSpec.describe RodaGen::Generators::Project do
  def generate(name, opts = {})
    Dir.mktmpdir do |dir|
      orig_cwd = Dir.pwd
      Dir.chdir(dir)
      # Each example generates into its own fresh mktmpdir, so there are
      # never file conflicts — no --force needed (it no longer exists).
      generator = described_class.new(
        [name],
        { git: false }.merge(opts)
      )
      # silence output during specs
      capture_stdout { generator.invoke_all }
      yield File.join(dir, name)
    ensure
      Dir.chdir(orig_cwd)
    end
  end

  def capture_stdout
    out = StringIO.new
    orig = $stdout
    $stdout = out
    yield
    out.string
  ensure
    $stdout = orig
  end

  # The generator takes no flags (only the internal --git). There is one code
  # path: audit, auth, settings, admin, web-push, flags/A-B, and browser-test
  # scaffolding are always on; no example/demo code exists.
  describe 'directory structure' do
    it 'creates all expected infrastructure + audit files' do
      generate('tmpapp') do |root|
        %w[
          Gemfile Rakefile config.ru tmpapp.rb models.rb
          config/settings.yml config/settings/development.yml
          .gitignore .rubocop.yml .erb_lint.yml .ruby-version
          .bundle/config
          bin/setup bin/console
          config/boot.rb config/database.rb config/console.rb
          config/initializers/00_environments.rb
          config/initializers/01_logger.rb
          config/initializers/10_database.rb
          config/initializers/15_mail.rb
          config/initializers/37_shrine.rb
          config/initializers/51_locale_kit.rb
          config/initializers/52_consent_kit.rb
          config/initializers/55_audit_log.rb
          config/initializers/57_rodauth.rb
          lib/tasks/db.rake lib/tasks/console.rake lib/tasks/spec.rake
          lib/tasks/secrets.rake lib/tasks/audit.rake
          lib/daemon/base.rb
          lib/audit_context.rb lib/rbac_audit.rb
          assets/javascripts/upload.js views/_upload_zone.erb
          spec/web/upload_zone_spec.rb spec/browser/uat/upload_spec.rb
          spec/web/consent_banner_spec.rb spec/browser/uat/consent_nojs_spec.rb
          models/audit_log.rb
          models/audit_actor_type.rb
          models/audit_action.rb
          models/audit_status.rb
          models/account.rb
          models/account_profile.rb
          models/role.rb
          models/privilege.rb
          models/account_role.rb
          models/role_privilege.rb
          models/account_privilege.rb
          helpers/audit_helper.rb
          helpers/authorization_helper.rb
          helpers/feature_flag_helper.rb
          helpers/split_helper.rb
          routes/heartbeat.rb
          routes/admin.rb
          routes/push.rb
          lib/daemon/push_sender.rb
          bin/push_sender
          models/push_subscription.rb
          config/initializers/60_web_push.rb
          config/initializers/61_flipper.rb
          config/initializers/62_split.rb
          lib/tasks/flags.rake
          lib/tasks/split.rake
          views/admin/flags.erb
          views/mailers/account_unlocked.erb
          spec/daemons/push_sender_spec.rb
          spec/web/admin_spec.rb
          views/layout.erb
          views/rodauth/create-account.erb
          locales/en.yml locales/sv.yml locales/tru.yml
          assets/stylesheets/app.css
          assets/javascripts/app.js
          public/favicon.svg public/robots.txt
          db/seeds.rb
          db/migrate/001_create_audit_log.rb
          db/migrate/002_create_countries.rb
          db/migrate/003_create_languages.rb
          db/migrate/004_create_currencies.rb
          db/migrate/005_create_country_languages.rb
          db/migrate/006_create_country_time_zones.rb
          db/migrate/007_create_country_calling_codes.rb
          db/migrate/008_create_country_exit_codes.rb
          db/migrate/009_create_accounts.rb
          db/migrate/010_create_rodauth_features.rb
          db/migrate/011_create_authorization.rb
          db/migrate/012_create_account_profiles.rb
          db/migrate/013_create_settings.rb
          db/migrate/014_create_push_subscriptions.rb
          models/country.rb models/language.rb models/currency.rb
          models/country_language.rb models/country_time_zone.rb
          models/country_calling_code.rb models/country_exit_code.rb
          spec/models/country_spec.rb spec/models/language_spec.rb
          spec/models/currency_spec.rb spec/models/country_language_spec.rb
          spec/models/country_time_zone_spec.rb
          spec/models/country_calling_code_spec.rb
          spec/models/country_exit_code_spec.rb
          spec/spec_helper.rb
          spec/web/heartbeat_spec.rb
          spec/models/audit_log_spec.rb
          spec/web/audit_log_spec.rb
          deploy/Caddyfile deploy/logrotate/tmpapp-caddy deploy/systemd/tmpapp.service
          deploy/systemd/tmpapp-audit-partition.service
          deploy/systemd/tmpapp-audit-partition.timer
          spec/browser/spec_helper.rb
          spec/browser/wcag/auth_pages_spec.rb
          spec/browser/uat/auth_spec.rb
          README.md
        ].each do |path|
          expect(File.exist?(File.join(root, path))).to be(true), "missing: #{path}"
        end
      end
    end

    it 'ships no example/demo code or cleanup machinery at all' do
      generate('tmpapp') do |root|
        %w[
          bin/ping bin/welcome_mailer bin/cleanup-examples
          lib/daemon/ping.rb lib/daemon/welcome_mailer.rb
          models/counter.rb
          routes/example.rb
          views/example/time.erb views/example/counter.erb
          views/example/mailer.erb views/example/echo.erb
          views/example/upload.erb
          views/mailers/welcome.erb
          db/migrate/014_create_counters.rb db/migrate/015_create_uploads.rb
          spec/models/counter_spec.rb
          spec/web/example_spec.rb
          spec/daemons/ping_spec.rb spec/daemons/welcome_mailer_spec.rb
          spec/browser/wcag/example_pages_spec.rb
          spec/browser/uat/counter_spec.rb
        ].each do |path|
          expect(File.exist?(File.join(root, path))).to be(false), "unexpected example file: #{path}"
        end
      end
    end

    it 'makes every bin/* file executable' do
      generate('tmpapp') do |root|
        Dir.glob(File.join(root, 'bin/*')).each do |path|
          expect(File.executable?(path)).to be(true), "not executable: #{path}"
        end
      end
    end

    it 'does not create a bin/<app_name> web launcher' do
      generate('tmpapp') do |root|
        expect(File.exist?(File.join(root, 'bin/tmpapp'))).to be false
      end
    end

    it 'interpolates app name into Ruby class declaration' do
      generate('tmpapp') do |root|
        content = File.read(File.join(root, 'tmpapp.rb'))
        expect(content).to match(/class Tmpapp < Roda/)
      end
    end

    it 'derives .ruby-version from default RUBY_VERSION' do
      generate('tmpapp') do |root|
        expect(File.read(File.join(root, '.ruby-version')).strip).to eq(RUBY_VERSION)
      end
    end

    it 'pins Ruby in Gemfile' do
      generate('tmpapp') do |root|
        expect(File.read(File.join(root, 'Gemfile'))).to include(%(ruby '#{RUBY_VERSION}'))
      end
    end

    it 'ships Office365 SMTP defaults in the secrets template' do
      generate('tmpapp') do |root|
        secrets = File.read(File.join(root, 'lib/tasks/secrets.rake'))
        expect(secrets).to include('smtp.office365.com')
      end
    end

    it 'derives available_locales from I18n' do
      generate('tmpapp') do |root|
        locale_kit = File.read(File.join(root, 'config/initializers/51_locale_kit.rb'))
        expect(locale_kit).to include('I18n.available_locales')
      end
    end

    it 'declares distinct web + app database URLs in the secrets template' do
      generate('tmpapp') do |root|
        secrets = File.read(File.join(root, 'lib/tasks/secrets.rake'))
        expect(secrets).to match(/^\s+url:.*tmpapp_web/)
        expect(secrets).to match(/^\s+app_url:.*tmpapp_app/)
      end
    end

    it 'db.rake auto-grants web-role privileges after every migration' do
      generate('tmpapp') do |root|
        rake = File.read(File.join(root, 'lib/tasks/db.rake'))
        expect(rake).to include('def grant_web_privileges!')
        expect(rake).to include('GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES')
        expect(rake).to include('GRANT USAGE, SELECT, UPDATE')
        expect(rake).to include('ALTER DEFAULT PRIVILEGES IN SCHEMA public')
        # Called from within migrate, after Sequel::Migrator.run.
        expect(rake).to match(/Sequel::Migrator\.run.*\n\n\s*grant_web_privileges!/m)
      end
    end

    it 'config/database.rb selects app_url under DATABASE_ROLE=app, falling back to url' do
      generate('tmpapp') do |root|
        db = File.read(File.join(root, 'config/database.rb'))
        expect(db).to include("ENV['DATABASE_ROLE'] == 'app'")
        expect(db).to include('TmpappConfig.database')
        expect(db).to include('app_url')
      end
    end

    it 'sets DATABASE_ROLE=app in every admin-context entry point' do
      generate('tmpapp') do |root|
        admin_paths = %w[
          lib/tasks/db.rake
          lib/tasks/console.rake
          lib/tasks/audit.rake
          config/console.rb
        ]
        admin_paths.each do |path|
          content = File.read(File.join(root, path))
          expect(content).to match(/ENV\['DATABASE_ROLE'\]\s*=\s*'app'/),
                             "#{path} doesn't set ENV['DATABASE_ROLE'] = 'app'"
        end
      end
    end

    it 'does NOT set DATABASE_ROLE in web-context entry points' do
      generate('tmpapp') do |root|
        web_paths = %w[config.ru tmpapp.rb]
        web_paths.each do |path|
          content = File.read(File.join(root, path))
          expect(content).not_to match(/DATABASE_ROLE/),
                                 "#{path} should leave DATABASE_ROLE unset (web is the default)"
        end
      end
    end

    it 'orders default migrations: audit, ISO reference set, auth set, settings, push subscriptions, gdpr' do
      generate('tmpapp') do |root|
        migrations = Dir.glob(File.join(root, 'db/migrate/*.rb')).map { |f| File.basename(f) }.sort
        expect(migrations).to eq(%w[
                                   001_create_audit_log.rb
                                   002_create_countries.rb
                                   003_create_languages.rb
                                   004_create_currencies.rb
                                   005_create_country_languages.rb
                                   006_create_country_time_zones.rb
                                   007_create_country_calling_codes.rb
                                   008_create_country_exit_codes.rb
                                   009_create_accounts.rb
                                   010_create_rodauth_features.rb
                                   011_create_authorization.rb
                                   012_create_account_profiles.rb
                                   013_create_settings.rb
                                   014_create_push_subscriptions.rb
                                   015_create_gdpr_requests.rb
                                 ])
      end
    end

    it 'wires AuditHelper into the Roda app via initializer' do
      generate('tmpapp') do |root|
        init = File.read(File.join(root, 'config/initializers/55_audit_log.rb'))
        expect(init).to include('plugin AuditHelper')
      end
    end

    it 'bin/setup seeds initial audit partitions' do
      generate('tmpapp') do |root|
        expect(File.read(File.join(root, 'bin/setup'))).to include('rake audit:add_next[5]')
      end
    end

    it 'bin/setup provisions roles + creates the DB owned by the app role (PG 15+ public-schema rule)' do
      generate('tmpapp') do |root|
        setup = File.read(File.join(root, 'bin/setup'))
        expect(setup).to include('CREATE ROLE')
        expect(setup).to match(/createdb .*\$\{owner_args\[@\]/)
        expect(setup).to include('owner_args=(-O "$app_user")')
      end
    end

    it 'migration revokes UPDATE/DELETE/TRUNCATE from PUBLIC on audit_log.audit_log' do
      generate('tmpapp') do |root|
        sql = File.read(File.join(root, 'db/migrate/001_create_audit_log.rb'))
        expect(sql).to include('REVOKE UPDATE, DELETE, TRUNCATE ON audit_log.audit_log FROM PUBLIC')
      end
    end

    it 'ships a systemd timer for partition rollover firing daily at 03:15' do
      generate('tmpapp') do |root|
        timer = File.read(File.join(root, 'deploy/systemd/tmpapp-audit-partition.timer'))
        expect(timer).to include('OnCalendar=*-*-* 03:15:00')
        expect(timer).to include('Persistent=true')
        expect(timer).to include('Unit=tmpapp-audit-partition.service')

        service = File.read(File.join(root, 'deploy/systemd/tmpapp-audit-partition.service'))
        expect(service).to include('rake audit:add_next[2]')
        expect(service).to include('Type=oneshot')
      end
    end

    it 'hardens every systemd service unit' do
      generate('tmpapp') do |root|
        Dir[File.join(root, 'deploy/systemd/*.service')].each do |unit|
          service = File.read(unit)
          expect(service).to include('ProtectSystem=strict')
          expect(service).to include('ReadWritePaths=-/var/www/tmpapp/upload')
          expect(service).to include('SystemCallFilter=@system-service')
          # The comment names it, only the directive itself must stay absent
          expect(service).not_to match(/^MemoryDenyWriteExecute/)
        end

        puma = File.read(File.join(root, 'deploy/systemd/tmpapp.service'))
        expect(puma).to include('ExecStartPre=+/usr/bin/install')
      end
    end

    it 'README lists PG DB extensions loaded by config/database.rb' do
      generate('tmpapp') do |root|
        readme = File.read(File.join(root, 'README.md'))
        expect(readme).to include(':pg_auto_parameterize')
        expect(readme).to include(':pg_json')
      end
    end

    it 'README signposts roda generators' do
      generate('tmpapp') do |root|
        readme = File.read(File.join(root, 'README.md'))
        expect(readme).to include('roda g model NAME')
        expect(readme).to include('roda g route NAME')
        expect(readme).to include('roda g migration NAME')
        expect(readme).to include('roda g daemon NAME')
      end
    end

    it 'README signposts PARTITION_CADENCE' do
      generate('tmpapp') do |root|
        readme = File.read(File.join(root, 'README.md'))
        expect(readme).to include('AuditLog::PARTITION_CADENCE')
        expect(readme).to include('models/audit_log.rb')
      end
    end

    it 'wires r.rodauth into the main route block' do
      generate('tmpapp') do |root|
        app = File.read(File.join(root, 'tmpapp.rb'))
        expect(app).to include('r.rodauth')
      end
    end

    it 'isolates account_password_hashes in the rodauth_secrets schema with SECURITY DEFINER funcs' do
      generate('tmpapp') do |root|
        accounts = File.read(File.join(root, 'db/migrate/009_create_accounts.rb'))
        expect(accounts).to include('create_schema :rodauth_secrets')
        expect(accounts).to include('Rodauth.create_database_authentication_functions')
        expect(accounts).to include('REVOKE SELECT ON rodauth_secrets.account_password_hashes FROM PUBLIC')
      end
    end

    it 'audit hooks fire from the Rodauth initializer' do
      generate('tmpapp') do |root|
        rodauth = File.read(File.join(root, 'config/initializers/57_rodauth.rb'))
        expect(rodauth).to include('after_login')
        expect(rodauth).to include('after_create_account')
        expect(rodauth).to include('log_audit_event')
      end
    end

    it 'enables passkeys: webauthn features, gem, tables, views and throttle paths' do
      generate('tmpapp') do |root|
        rodauth = File.read(File.join(root, 'config/initializers/57_rodauth.rb'))
        expect(rodauth).to include(':webauthn, :webauthn_login, :webauthn_autofill, :webauthn_modify_email')

        expect(File.read(File.join(root, 'Gemfile'))).to include("gem 'webauthn'")

        features = File.read(File.join(root, 'db/migrate/010_create_rodauth_features.rb'))
        expect(features).to include('create_table(:account_webauthn_user_ids)')
        expect(features).to include('create_table(:account_webauthn_keys)')

        %w[webauthn-setup webauthn-auth webauthn-remove webauthn-autofill multi-phase-login].each do |view|
          expect(File.exist?(File.join(root, "views/rodauth/#{view}.erb"))).to be(true)
        end

        rack_attack = File.read(File.join(root, 'config/initializers/25_rack_attack.rb'))
        expect(rack_attack).to include('/account/webauthn-login')
      end
    end

    it 'audits every RBAC table change via model hooks, not just the admin routes' do
      generate('tmpapp') do |root|
        migration = Dir.glob(File.join(root, 'db/migrate/*_create_audit_log.rb')).first
        codes     = File.read(migration)
        %w[account_role account_privilege role_privilege role privilege].each do |table|
          expect(File.read(File.join(root, "models/#{table}.rb"))).to include('include RbacAudit')
        end
        expect(codes).to include('rbac.account_role.grant', 'rbac.role_privilege.revoke', 'rbac.role.update')
      end
    end

    it 'publishes a per-request audit actor so grants are attributable' do
      generate('tmpapp') do |root|
        initializer = File.read(File.join(root, 'config/initializers/55_audit_log.rb'))
        expect(initializer).to include('AuditContext.resolver')
        expect(File.read(File.join(root, 'config/initializers/01_logger.rb'))).to include('plugin :hooks')
      end
    end

    it 'ships a Tailwind-compiled CSS bundle wired into the :assets plugin' do
      generate('tmpapp') do |root|
        app    = File.read(File.join(root, 'assets/stylesheets/app.css'))
        static = File.read(File.join(root, 'config/initializers/43_static.rb'))

        expect(app).to include('@layer base')
        expect(app).to match(/var\(--/)

        # :assets bundle points at the Tailwind-compiled stylesheet.
        expect(static).to include('app: %w[.compiled/app.css]')
      end
    end

    it 'auth migration seeds default roles + privileges (incl. unlock + flags)' do
      generate('tmpapp') do |root|
        sql = File.read(File.join(root, 'db/migrate/011_create_authorization.rb'))
        expect(sql).to include("role: 'admin'")
        expect(sql).to include("privilege: 'accounts.impersonate'")
        expect(sql).to include("privilege: 'accounts.unlock'")
        expect(sql).to include("privilege: 'flags.read'")
        expect(sql).to include("privilege: 'flags.manage'")
      end
    end

    it 'ships the admin area: /admin hash_branch with impersonation + unlock + flags' do
      generate('tmpapp') do |root|
        admin = File.read(File.join(root, 'routes/admin.rb'))
        expect(admin).to include("hash_branch('admin')")
        expect(admin).to include("require_privilege! 'accounts.impersonate'")
        expect(admin).to include('start_impersonation!(target)')
        helper = File.read(File.join(root, 'helpers/impersonation_helper.rb'))
        expect(helper).to include('rodauth.become_account(target)')
        expect(admin).to include("require_privilege! 'accounts.unlock'")
        expect(admin).to include("require_privilege! 'flags.read'")
        expect(admin).to include("require_privilege! 'flags.manage'")
      end
    end

    it 'ships web-push plumbing: subscribe route, daemon, VAPID initializer, mailer route' do
      generate('tmpapp') do |root|
        expect(File.read(File.join(root, 'routes/push.rb'))).to include("hash_branch('push')")
        expect(File.read(File.join(root, 'lib/daemon/push_sender.rb'))).to include('WebPush.payload_send')
        expect(File.read(File.join(root, 'config/initializers/60_web_push.rb'))).to include('VAPID_OPTIONS')
        # The real (non-example) mailer route replaces the retired welcome demo.
        mailer = File.read(File.join(root, 'config/initializers/50_mailer.rb'))
        expect(mailer).to include("r.mail 'account-unlocked'")
        expect(mailer).not_to include("r.mail 'welcome'")
      end
    end

    it 'ships flags + A/B engines with no mounted UIs' do
      generate('tmpapp') do |root|
        expect(File.read(File.join(root, 'config/initializers/61_flipper.rb'))).to include('Flipper.configure')
        expect(File.read(File.join(root, 'config/initializers/62_split.rb'))).to include('Split.configure')
        expect(File.read(File.join(root, 'Gemfile'))).to include("gem 'flipper'")
        # Explicitly NOT the mounted third-party UIs (declarations, not the
        # explanatory "no flipper-ui" comment).
        gemfile = File.read(File.join(root, 'Gemfile'))
        expect(gemfile).not_to include("gem 'flipper-ui'")
        expect(File.read(File.join(root, 'config.ru'))).not_to include('Split::Dashboard')
      end
    end

    it 'keeps Shrine infrastructure (gems + initializer) without the upload demo' do
      generate('tmpapp') do |root|
        expect(File.exist?(File.join(root, 'config/initializers/37_shrine.rb'))).to be(true)
        expect(File.read(File.join(root, 'Gemfile'))).to include("gem 'shrine'")
        expect(File.exist?(File.join(root, 'routes/example.rb'))).to be(false)
      end
    end
  end

  describe 'browser-test scaffolding (always on)' do
    it 'spec_helper.rb reads PLAYWRIGHT_BROWSER from env, defaulting to firefox' do
      generate('tmpapp') do |root|
        helper = File.read(File.join(root, 'spec/browser/spec_helper.rb'))
        expect(helper).to include("ENV.fetch('PLAYWRIGHT_BROWSER', 'firefox')")
        expect(helper).to include(':playwright')
      end
    end

    it 'spec.rake exposes test:browser, test:browser:wcag, test:browser:uat, and test:all' do
      generate('tmpapp') do |root|
        rake = File.read(File.join(root, 'lib/tasks/spec.rake'))
        expect(rake).to include('task :browser, %i[browser]')
        expect(rake).to include('namespace :browser')
        expect(rake).to include('task wcag:')
        expect(rake).to include('task :uat, %i[browser]')
        expect(rake).to include('task :all')
      end
    end

    it 'bin/setup installs the gem-matched playwright browser conditionally' do
      generate('tmpapp') do |root|
        setup = File.read(File.join(root, 'bin/setup'))
        expect(setup).to include('command -v npm')
        expect(setup).to include('Playwright::COMPATIBLE_PLAYWRIGHT_VERSION')
        expect(setup).to include('npx playwright install firefox')
      end
    end

    it 'ships a package.json and git-ignores node_modules' do
      generate('tmpapp') do |root|
        expect(File.exist?(File.join(root, 'package.json'))).to be(true)
        pkg = File.read(File.join(root, 'package.json'))
        expect(pkg).to include('"private": true')
        expect(File.read(File.join(root, '.gitignore'))).to include('node_modules/')
      end
    end
  end

  describe 'ruby version pinning (always the running RUBY_VERSION)' do
    it 'writes RUBY_VERSION to .ruby-version, Gemfile, and rubocop TargetRubyVersion' do
      generate('tmpapp') do |root|
        target = RUBY_VERSION.split('.').first(2).join('.')
        expect(File.read(File.join(root, '.ruby-version')).strip).to eq(RUBY_VERSION)
        expect(File.read(File.join(root, 'Gemfile'))).to include(%(ruby '#{RUBY_VERSION}'))
        expect(File.read(File.join(root, '.rubocop.yml'))).to include("TargetRubyVersion: #{target}")
      end
    end
  end

  describe 'git init' do
    it 'creates a single initial commit' do
      Dir.mktmpdir do |dir|
        orig_cwd = Dir.pwd
        Dir.chdir(dir)
        capture_stdout do
          described_class.new(['tmpapp']).invoke_all
        end
        Dir.chdir(File.join(dir, 'tmpapp'))
        log = `git log --oneline`
        expect(log.lines.size).to eq(1)
        expect(log).to match(/Initial scaffold from roda-gen/)
      ensure
        Dir.chdir(orig_cwd)
      end
    end
  end
end
