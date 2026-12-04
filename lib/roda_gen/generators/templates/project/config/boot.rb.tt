# frozen_string_literal: true

require 'bundler/setup'

# Roda's :environments plugin treats an unknown RACK_ENV as a no-op, so the app
# would boot with development defaults (insecure cookies, no SMTP, no freeze)
ALLOWED_RACK_ENVS = %w[development test production].freeze
rack_env = ENV.fetch('RACK_ENV', 'development')
unless ALLOWED_RACK_ENVS.include?(rack_env)
  abort "RACK_ENV=#{rack_env.inspect} is not recognised, must be one of: #{ALLOWED_RACK_ENVS.join(', ')}"
end

# Before Bundler.require so the load-path cache covers gem requires too
require 'bootsnap'
Bootsnap.setup(
  cache_dir:          'tmp/cache',
  development_mode:   rack_env != 'production',
  load_path_cache:    true,
  compile_cache_iseq: true,
  compile_cache_yaml: true
)

Bundler.require(:default, rack_env.to_sym)
