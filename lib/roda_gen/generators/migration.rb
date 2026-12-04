# frozen_string_literal: true

require 'thor'
require 'thor/group'

module RodaGen
  module Generators
    # Scaffolds an empty Sequel migration under db/migrate/. The filename
    # auto-numbers past whatever's already in db/migrate/.
    #
    # NAME is free-form snake_case (e.g. `add_email_to_accounts`); the
    # generator wraps an empty `change do ... end` block — fill in the
    # body yourself.
    class Migration < Thor::Group
      include Thor::Actions
      include MigrationNumbering

      def self.exit_on_failure? = true

      argument :raw_name, type: :string, banner: 'NAME'

      class_option :force, type: :boolean, default: false,
                           desc: 'Overwrite existing files without prompting'

      attr_reader :app, :migration_name, :migration_filename

      def self.source_root
        File.expand_path('templates/migration', __dir__)
      end

      def validate_context
        @context = ProjectContext.new
        @app     = @context.app
      rescue ProjectContext::NotAProject => e
        say_error e.message
        exit 1
      end

      def validate_name
        unless AppName::VALID.match?(raw_name)
          say_error "invalid migration name #{raw_name.inspect}: must match #{AppName::VALID.source}"
          exit 1
        end
        @migration_name = raw_name
      end

      def calculate_migration_filename
        @migration_filename = next_migration_filename(@migration_name)
      end

      def set_destination
        self.destination_root = @context.root
      end

      def render_tree
        directory '.', '.'
      end

      def print_next_steps
        say <<~MSG, :green

          Edit db/migrate/#{@migration_filename}.rb to fill in the change block.
          Then: bundle exec rake db:up
        MSG
      end
    end
  end
end
