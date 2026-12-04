# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

# Shared helpers for the in-project subcommand specs (daemon, model,
# migration, route). Each spec generates a base app into a tmp dir,
# then invokes the subcommand inside that dir.
module SubcommandHelpers
  def in_generated_project(app_name = 'tmpapp')
    Dir.mktmpdir do |dir|
      orig_cwd = Dir.pwd
      Dir.chdir(dir)
      capture_stdout do
        RodaGen::Generators::Project.new(
          [app_name],
          git: false, force: true
        ).invoke_all
      end

      Dir.chdir(File.join(dir, app_name))
      yield File.join(dir, app_name)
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
end

RSpec.configure { |c| c.include SubcommandHelpers }
