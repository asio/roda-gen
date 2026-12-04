# frozen_string_literal: true

require 'thor'
require 'thor/group'

module RodaGen
  module Generators
    # Scaffolds a hash_branch route + index/show ERB views + a matching
    # web spec for an existing model. Mirrors the route slice of the
    # former `resource` command; the model + migration come from
    # `roda g model`.
    #
    # Pluralization is naïve (singular + 's') — pass --plural for
    # irregulars (`person --plural people`).
    class Route < Thor::Group
      include Thor::Actions

      def self.exit_on_failure? = true

      argument :raw_name, type: :string, banner: 'NAME'

      class_option :force,  type: :boolean, default: false,
                            desc: 'Overwrite existing files without prompting'
      class_option :plural, type: :string,  default: nil,
                            desc: 'Plural form (default: NAME + "s")'

      attr_reader :app, :resource, :resource_name, :plural

      def self.source_root
        File.expand_path('templates/route', __dir__)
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

      def set_destination
        self.destination_root = @context.root
      end

      def render_tree
        directory '.', '.'
      end

      def print_next_steps
        say <<~MSG, :green

          curl http://localhost:9292/#{plural}         # index
        MSG
      end
    end
  end
end
