# frozen_string_literal: true

require 'thor'
require 'thor/group'

module RodaGen
  module Generators
    # Scaffolds a daemon under lib/daemon/<name>.rb (plain Ruby subclass
    # of Daemons::Base) plus bin/<name> and spec/daemons/<name>_spec.rb.
    # The generated daemon listens on a PG channel named after the daemon by
    # default; override with --channel. For a polling daemon (no DB), edit the
    # generated file to call `run_polling(interval: …)` instead of
    # `run_listening(…)`.
    class Daemon < Thor::Group
      include Thor::Actions

      # Daemons the project scaffold ships under lib/daemon/; generating
      # over them breaks the daemon layer, --force included.
      SHIPPED = %w[base gdpr_worker push_sender shrine_cache_cleaner].freeze

      def self.exit_on_failure? = true

      argument :raw_name, type: :string, banner: 'NAME'

      class_option :force,   type: :boolean, default: false,
                             desc: 'Overwrite existing files without prompting'
      class_option :channel, type: :string,  default: nil,
                             desc: 'PG channel name (default: NAME)'

      attr_reader :app, :daemon, :daemon_name, :channel

      def self.source_root
        File.expand_path('templates/daemon', __dir__)
      end

      def validate_context
        @context = ProjectContext.new
        @app     = @context.app
      rescue ProjectContext::NotAProject => e
        say_error e.message
        exit 1
      end

      # The channel becomes a method name (handle_<channel>) in the
      # generated daemon, so it gets the same snake_case constraint as
      # every other name.
      def validate_name
        @daemon      = AppName.new(raw_name)
        @daemon_name = @daemon.snake
        @channel     = options[:channel] || @daemon_name

        if SHIPPED.include?(@daemon_name)
          say_error "#{@daemon_name.inspect} is a daemon the scaffold ships, pick another name"
          exit 1
        end

        unless AppName::VALID.match?(@channel)
          say_error "invalid channel #{@channel.inspect}: must match #{AppName::VALID.source}"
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

      def make_bin_executable
        chmod "bin/#{daemon_name}", 0o755, verbose: false
      end

      # Guarded so --force re-runs do not append the line twice
      def add_to_procfile
        procfile = File.join(destination_root, 'Procfile.dev')
        return unless File.exist?(procfile)
        return if File.read(procfile).match?(/^#{Regexp.escape(daemon_name)}:/)

        append_to_file 'Procfile.dev', "#{daemon_name}: bundle exec bin/#{daemon_name}\n"
      end

      def print_next_steps
        say <<~MSG, :green

          Launch with: bundle exec bin/#{daemon_name} (bin/dev now runs it too, see Procfile.dev)
        MSG
      end
    end
  end
end
