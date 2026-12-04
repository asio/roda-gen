# frozen_string_literal: true

require 'thor'
require 'thor/group'

module RodaGen
  module Generators
    class Project < Thor::Group
      include Thor::Actions

      def self.exit_on_failure? = true

      argument :raw_app_name, type: :string, banner: 'APP_NAME'

      # Internal-only — not exposed in cli.rb. The project_spec test
      # helper passes `git: false` to skip the initial commit step and
      # keep the unit suite fast.
      class_option :git, type: :boolean, default: true

      # Readers so Thor's `%app_name%` filename interpolation (which calls
      # send(:app_name)) finds the snake-cased name, and so templates can
      # use bare app_name/app/ruby_version/etc.
      attr_reader :app, :app_name, :ruby_version, :ruby_target

      def self.source_root
        File.expand_path('templates/project', __dir__)
      end

      def validate_name
        @app = AppName.new(raw_app_name)
        @app_name = @app.snake
      rescue AppName::InvalidName => e
        say_error e.message
        exit 1
      end

      def set_destination
        self.destination_root = File.expand_path(@app.snake)
      end

      # The generated project always pins the Ruby running `roda` — its
      # .ruby-version and Gemfile match the interpreter that scaffolded it.
      def capture_ruby_version
        @ruby_version = RUBY_VERSION
        @ruby_target  = @ruby_version.split('.').first(2).join('.')
      end

      def render_tree
        directory '.', '.'
      end

      # Templates under templates/project/db/migrate/ are intentionally stored
      # WITHOUT a numeric prefix (e.g. `create_audit_log.rb.tt`, not
      # `001_create_audit_log.rb.tt`) so built-in migrations can be added or
      # reordered without renaming-shuffle churn.
      #
      # This constant is the single source of truth for the order migrations
      # get numbered in. To add a new built-in migration:
      #   1. Drop the template at db/migrate/<bare_name>.rb.tt
      #   2. Add `<bare_name>` to this list in the position it should occupy
      MIGRATION_ORDER = %w[
        create_audit_log
        create_countries
        create_languages
        create_currencies
        create_country_languages
        create_country_time_zones
        create_country_calling_codes
        create_country_exit_codes
        create_accounts
        create_rodauth_features
        create_authorization
        create_account_profiles
        create_settings
        create_push_subscriptions
        create_gdpr_requests
      ].freeze

      # Walk MIGRATION_ORDER and prepend a sequential %03d_ prefix to each
      # surviving file. Anything left in db/migrate/ that isn't in the order
      # list (a hand-added migration?) gets numbered after the ordered set,
      # alphabetically.
      def number_migrations
        migrate_dir = File.join(destination_root, 'db/migrate')
        return unless File.directory?(migrate_dir)

        ordered = MIGRATION_ORDER.filter_map do |name|
          path = File.join(migrate_dir, "#{name}.rb")
          File.exist?(path) ? path : nil
        end

        leftovers = Dir.glob(File.join(migrate_dir, '*.rb'))
                       .reject { |f| ordered.include?(f) }
                       .reject { |f| File.basename(f) =~ /^\d+_/ } # already numbered
                       .sort

        (ordered + leftovers).each_with_index do |path, i|
          basename = File.basename(path)
          new_name = format('%03d_%s', i + 1, basename)
          File.rename(path, File.join(migrate_dir, new_name))
        end
      end

      def make_bins_executable
        Dir.glob(File.join(destination_root, 'bin', '*')).each do |path|
          chmod "bin/#{File.basename(path)}", 0o755, verbose: false
        end
      end

      def git_init
        return unless options[:git]

        inside destination_root do
          @git_ok = system('git init -q') &&
                    system('git add .') &&
                    system(%(git commit --quiet -m "Initial scaffold from roda-gen v#{RodaGen::VERSION}"))
        end

        return if @git_ok

        say <<~MSG, :yellow

          git commit failed (a pre-commit hook, missing user.name/email, or similar).
          The project was still generated; run `git commit` yourself in #{@app.snake}/
          once the issue is sorted.
        MSG
      rescue Errno::ENOENT
        say 'git not found, skipping initial commit', :yellow
      end

      def print_next_steps
        lines = [
          '',
          "Created #{@app.snake}/",
          '',
          'Next:',
          "  cd #{@app.snake}",
          '  bin/setup                                  # bundle, createdb, migrate, seed partitions, CSS build',
          '  bin/dev                                    # start web + tailwind --watch (foreman)'
        ]
        say "#{lines.join("\n")}\n", :green
      end
    end
  end
end
