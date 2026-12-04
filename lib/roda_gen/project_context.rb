# frozen_string_literal: true

module RodaGen
  # Detects that the cwd looks like a roda-gen project and derives the
  # application's AppName from the project file structure. Used by every
  # in-project subcommand (`daemon`, `db_daemon`, `resource`).
  class ProjectContext
    class NotAProject < StandardError; end

    MARKERS = %w[config/boot.rb config/database.rb Gemfile].freeze

    attr_reader :root, :app

    def initialize(root = Dir.pwd)
      @root = root

      missing = MARKERS.reject { |m| File.exist?(File.join(root, m)) }
      unless missing.empty?
        raise NotAProject,
              "cwd #{root.inspect} doesn't look like a roda-gen project " \
              "(missing #{missing.join(', ')})"
      end

      app_file = Dir[File.join(root, '*.rb')].find { |f| File.read(f).match?(/^\s*class\s+\w+\s*<\s*Roda\b/) }
      raise NotAProject, "no <name>.rb with `class X < Roda` at #{root.inspect}" unless app_file

      @app = AppName.new(File.basename(app_file, '.rb'))
    end
  end
end
