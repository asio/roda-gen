# frozen_string_literal: true

require_relative 'lib/roda_gen/version'
require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

desc 'Reinstall from source: uninstall any installed roda-gen, then build + install the current version'
task reinstall: :build do
  # Run gem in/out under the real (pre-Bundler) env so uninstall/install target
  # the global gem home, not the bundle's — otherwise `bundle exec rake reinstall`
  # can't find the installed roda-gen and installs into the wrong GEM_HOME.
  Bundler.with_unbundled_env do
    sh 'gem uninstall roda-gen --all --executables --force || true'
    sh "gem install pkg/roda-gen-#{RodaGen::VERSION}.gem"
  end
end

task default: %i[spec rubocop]
