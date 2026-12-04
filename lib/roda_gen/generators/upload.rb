# frozen_string_literal: true

require 'thor'
require 'thor/group'

module RodaGen
  module Generators
    # Scaffolds the protected-upload flow on top of the wired Shrine
    # infrastructure (config/initializers/37_shrine.rb, _upload_zone.erb,
    # upload.js): an uploader + model pair, a create_<plural> migration,
    # routes/<plural>.rb with the direct-upload mount at /<plural>/cache
    # and authenticated per-account serving, the index view with the drop
    # zone, and a web spec driving the whole flow.
    #
    # Pluralization is naïve (singular + 's') — pass --plural for
    # irregulars (`attachment --plural attachments` is fine, `box` is not).
    class Upload < Thor::Group
      include Thor::Actions
      include MigrationNumbering

      def self.exit_on_failure? = true

      argument :raw_name, type: :string, banner: 'NAME'

      class_option :force,  type: :boolean, default: false,
                            desc: 'Overwrite existing files without prompting'
      class_option :plural, type: :string,  default: nil,
                            desc: 'Plural form (default: NAME + "s")'

      attr_reader :app, :resource, :resource_name, :plural, :migration_filename

      def self.source_root
        File.expand_path('templates/upload', __dir__)
      end

      def validate_context
        @context = ProjectContext.new
        @app     = @context.app
      rescue ProjectContext::NotAProject => e
        say_error e.message
        exit 1
      end

      def validate_name
        @resource      = AppName.new(raw_name)
        @resource_name = @resource.snake
        @plural        = options[:plural] || "#{@resource.snake}s"

        unless AppName::VALID.match?(@plural)
          say_error "invalid plural #{@plural.inspect}: must match #{AppName::VALID.source}"
          exit 1
        end
      rescue AppName::InvalidName => e
        say_error e.message
        exit 1
      end

      def calculate_migration_filename
        @migration_filename = next_migration_filename("create_#{@plural}")
      end

      def set_destination
        self.destination_root = @context.root
      end

      def render_tree
        directory '.', '.'
      end

      def print_next_steps
        say <<~MSG, :green

          bundle exec rake db:up                       # apply the migration

          What stays manual (README: Uploads and protected serving):
            * burst throttle for /#{plural}/cache in config/initializers/25_rack_attack.rb
            * production: the X-Accel block and request_body cap in deploy/Caddyfile
            * a MIME allowlist in models/#{resource_name}_uploader.rb before taking arbitrary uploads
        MSG
      end
    end
  end
end
