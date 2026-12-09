# frozen_string_literal: true

# Capybara's in-process Puma uses Rack::Handler::Puma and does NOT read this file

threads_count = ENV.fetch('PUMA_THREADS', 5).to_i
threads threads_count, threads_count

environment ENV.fetch('RACK_ENV', 'development')

if ENV.fetch('RACK_ENV', 'development') == 'production'
  # umask=0117 gives mode 0660, pair with Group=caddy in the systemd unit so Caddy
  # can read it. Path must match deploy/Caddyfile
  bind "unix://#{File.expand_path('../tmp/puma.sock', __dir__)}?umask=0117"

  workers ENV.fetch('PUMA_WORKERS', 2).to_i

  # Puma turns preload_app on once workers > 1, booting Sequel's libpq socket in the
  # master before forking. Sequel is not fork-aware, so the shared fd corrupts and pg segfaults
  preload_app! false
else
  # Loopback only: dev serves exception pages and the profiler, and a forgotten
  # RACK_ENV on a server must not expose them. HOST=0.0.0.0 bin/dev opts into
  # LAN access for phone testing
  port ENV.fetch('PORT', 9292), ENV.fetch('HOST', '127.0.0.1')
end

plugin :tmp_restart
