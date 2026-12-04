# frozen_string_literal: true

require_relative 'lib/roda_gen/version'

Gem::Specification.new do |spec|
  spec.name          = 'roda-gen'
  spec.version       = RodaGen::VERSION
  spec.authors       = ['Marcel Asio']
  spec.summary       = 'Opinionated scaffolder for Roda+Sequel+PostgreSQL web applications'
  spec.description   = 'Generates a fully wired Roda project: Sequel/PG, Redis sessions, ' \
                       'Tailwind v4 + daisyUI asset pipeline (npm at build time only), ' \
                       'rack-attack, security headers, locale_kit, consent_kit, ' \
                       'Rodauth + RBAC + profile auth, partitioned audit log, ' \
                       'sequel-listen_job daemons, systemd + nginx deployment artifacts.'
  spec.license       = 'MIT'
  spec.required_ruby_version = '>= 3.4'

  # Dir['lib/**/*'] omits files whose name starts with `.` by default,
  # which would silently drop every dotfile template (.env, .gitignore,
  # .ruby-version, .bundle/config, all .keep markers). FNM_DOTMATCH
  # includes them; filter out directory entries and the `.`/`..` entries
  # FNM_DOTMATCH also returns.
  spec.files = Dir.glob('lib/**/*', File::FNM_DOTMATCH)
                  .reject { |f| File.directory?(f) || f =~ %r{/\.\.?\z} } +
               Dir['bin/*'] +
               %w[README.md CHANGELOG.md LICENSE.txt]
  spec.bindir      = 'bin'
  spec.executables = ['roda']
  spec.require_paths = ['lib']

  spec.add_dependency 'thor', '~> 1.3'

  spec.add_development_dependency 'rake', '~> 13.0'
  spec.add_development_dependency 'rspec', '~> 3.13'
  spec.add_development_dependency 'rubocop', '~> 1.86'
  spec.add_development_dependency 'rubocop-performance', '~> 1.26'
  spec.add_development_dependency 'rubocop-rake', '~> 0.7'
  spec.add_development_dependency 'rubocop-rspec', '~> 3.9'
  spec.metadata['rubygems_mfa_required'] = 'true'
end
