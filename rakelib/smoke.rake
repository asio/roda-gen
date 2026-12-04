# frozen_string_literal: true

require 'English'

# Automated maintainer smoke test: generates a project under a fixed name,
# runs its real bin/setup against local PostgreSQL, boots it, and asserts
# the automatable parts of CHECKLIST.md. Deterministic on purpose — fixed
# app, database and role names, abort when leftovers exist, teardown only
# after a green run so failures stay inspectable.

SMOKE_APP   = 'smoketest_rodagen'
SMOKE_DIR   = File.expand_path("tmp/#{SMOKE_APP}", __dir__.delete_suffix('/rakelib'))
SMOKE_DBS   = ["#{SMOKE_APP}_development", "#{SMOKE_APP}_test"].freeze
SMOKE_ROLES = ["#{SMOKE_APP}_app", "#{SMOKE_APP}_web"].freeze
SMOKE_PORT  = 9293

desc 'Generate, set up, boot and assert a smoke project (slow; needs PostgreSQL, node, network)'
task :smoke do
  existing = `psql -X -Atc "SELECT datname FROM pg_database" postgres 2>/dev/null`.split
  abort 'smoke: psql cannot reach PostgreSQL' unless $CHILD_STATUS.success?
  clash = SMOKE_DBS & existing
  abort "smoke: #{clash.join(', ')} already exist — run `rake smoke:clean` first" unless clash.empty?
  abort "smoke: #{SMOKE_DIR} already exists — run `rake smoke:clean` first" if File.exist?(SMOKE_DIR)

  mkdir_p File.dirname(SMOKE_DIR)
  sh "#{File.expand_path('bin/roda', __dir__.delete_suffix('/rakelib'))} generate project #{SMOKE_APP}",
     chdir: File.dirname(SMOKE_DIR)
  # The generated app has its own bundle; without the unbundled env the
  # outer rake's BUNDLE_GEMFILE leaks in and setup installs the wrong Gemfile.
  Bundler.with_unbundled_env { sh './bin/setup', chdir: SMOKE_DIR }

  puma_log = File.join(SMOKE_DIR, 'tmp', 'smoke_puma.log')
  mkdir_p File.dirname(puma_log)
  puma = Bundler.with_unbundled_env do
    spawn({ 'RACK_ENV' => 'development' },
          'bundle', 'exec', 'puma', '-b', "tcp://127.0.0.1:#{SMOKE_PORT}",
          chdir: SMOKE_DIR, %i[out err] => puma_log)
  end
  begin
    require 'net/http'
    deadline = Time.now + 60
    loop do
      break if Net::HTTP.get_response(URI("http://127.0.0.1:#{SMOKE_PORT}/heartbeat/live")).code == '200'
    rescue StandardError
      abort "smoke: puma did not come up, see #{puma_log}" if Time.now > deadline
      sleep 0.5
    end

    sh({ 'SMOKE_DIR' => SMOKE_DIR, 'SMOKE_URL' => "http://127.0.0.1:#{SMOKE_PORT}" },
       'bundle', 'exec', 'rspec', '--default-path', 'smoke', '--fail-fast', '-f', 'doc', 'smoke')
  ensure
    Process.kill('INT', puma)
    Process.wait(puma)
  end

  Rake::Task['smoke:clean'].invoke
  puts 'smoke: green, artifacts cleaned'
end

namespace :smoke do
  desc 'Drop the smoke databases, roles and working tree'
  task :clean do
    SMOKE_DBS.each { |db| sh "dropdb --if-exists #{db}" }
    SMOKE_ROLES.each { |role| sh "dropuser --if-exists #{role}" }
    rm_rf SMOKE_DIR
  end
end
