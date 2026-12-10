# frozen_string_literal: true

require 'thor'

module RodaGen
  class CLI < Thor
    # The `generate` subcommand and its child commands. Defined first so
    # `subcommand 'generate', Generate` below can reference it.
    class Generate < Thor
      def self.exit_on_failure? = true

      desc 'project APP_NAME', 'Scaffold a new Roda+Sequel+PostgreSQL project'
      long_desc <<~DESC
        Generates an opinionated Roda application skeleton with PostgreSQL/Sequel,
        Redis-backed sessions, rack-attack, Tailwind v4 + daisyUI assets, locale_kit,
        consent_kit, Rodauth + RBAC + profile auth, partitioned audit log,
        browser-driven WCAG/accessibility tests (Playwright + axe-core), and
        systemd + Caddy deployment artifacts wired up.
      DESC
      def project(app_name) = Generators::Project.new([app_name], options).invoke_all

      desc 'daemon NAME', 'Generate a daemon under lib/daemon/ (LISTEN/NOTIFY by default)'
      long_desc <<~DESC
        Creates lib/daemon/NAME.rb (plain Ruby subclass of Daemons::Base),
        bin/NAME, spec/daemons/NAME_spec.rb, and a Procfile.dev entry. The generated daemon listens
        on a PG channel matching NAME by default; override with --channel. For
        a polling daemon (no DB), edit the generated file to call
        `run_polling(interval: …)` instead of `run_listening(…)`.
      DESC
      option :force,   type: :boolean, default: false, desc: 'Overwrite existing files'
      option :channel, type: :string,  default: nil,   desc: 'PG channel name (default: NAME)'
      def daemon(name) = Generators::Daemon.new([name], options).invoke_all

      desc 'model NAME', 'Generate a Sequel model + spec + create_<plural> migration'
      long_desc <<~DESC
        Creates models/NAME.rb, spec/models/NAME_spec.rb, and
        db/migrate/NNN_create_<plural>.rb (next available number).
        The default plural is NAME + 's'; override with --plural for irregulars.
      DESC
      option :force,  type: :boolean, default: false, desc: 'Overwrite existing files'
      option :plural, type: :string,  default: nil,   desc: 'Plural form (default: NAME + "s")'
      def model(name) = Generators::Model.new([name], options).invoke_all

      desc 'migration NAME', 'Generate an empty migration scaffold'
      long_desc <<~DESC
        Creates db/migrate/NNN_NAME.rb (next available number) wrapping an
        empty `Sequel.migration { change do ... end }` block. NAME must be
        snake_case (e.g. add_email_to_accounts).
      DESC
      option :force, type: :boolean, default: false, desc: 'Overwrite existing files'
      def migration(name) = Generators::Migration.new([name], options).invoke_all

      desc 'route NAME', 'Generate a route + index/show views + web spec'
      long_desc <<~DESC
        Creates routes/<plural>.rb (hash_branch with index + show),
        views/<plural>/{index,show}.erb, and spec/web/<plural>_spec.rb.
        Assumes the model already exists; run `roda generate model NAME` first.
        The default plural is NAME + 's'; override with --plural for irregulars.
      DESC
      option :force,  type: :boolean, default: false, desc: 'Overwrite existing files'
      option :plural, type: :string,  default: nil,   desc: 'Plural form (default: NAME + "s")'
      def route(name) = Generators::Route.new([name], options).invoke_all

      desc 'upload NAME', 'Generate a protected-upload flow (model + migration + route + view + spec)'
      long_desc <<~DESC
        Builds on the scaffold's wired Shrine infrastructure: creates
        models/NAME_uploader.rb and models/NAME.rb, a create_<plural>
        migration, routes/<plural>.rb with the direct-upload mount at
        /<plural>/cache and authenticated per-account serving with
        thumbnails, views/<plural>/index.erb with the drop zone, and
        spec/web/<plural>_spec.rb. The rack-attack throttle, the Caddy
        X-Accel block and the MIME allowlist stay manual, see the
        generated README's Uploads section.
      DESC
      option :force,  type: :boolean, default: false, desc: 'Overwrite existing files'
      option :plural, type: :string,  default: nil,   desc: 'Plural form (default: NAME + "s")'
      def upload(name) = Generators::Upload.new([name], options).invoke_all
    end

    def self.exit_on_failure? = true

    # Top-level commands resolve a unique prefix of their name. E.g.
    # `roda g …` and `roda gen …` both reach `roda generate …`. Subcommand
    # names (project, daemon, …) must be spelled out in full.
    def self.start(given_args = ARGV, config = {})
      given_args = resolve_prefix(given_args) if given_args.is_a?(Array)
      super
    end

    def self.resolve_prefix(args)
      return args if args.empty?

      head = args.first
      return args if head.nil? || head.empty? || head.start_with?('-')
      return args if all_commands.key?(head) || map.key?(head)

      matches = all_commands.keys.select { it.start_with?(head) }
      matches.size == 1 ? [matches.first] + args[1..] : args
    end

    desc 'generate KIND [ARGS]',
         'Run a generator (project | daemon | model | migration | route | upload)'
    long_desc <<~DESC
      Runs the named generator under the `generate` namespace. Any unique
      prefix of `generate` also works: `roda g …`, `roda gen …`,
      `roda gener …`. Subcommand names must be spelled out in full.

      Examples:
        roda generate project my_app           # scaffold a new project
        roda g daemon heartbeat                # PG LISTEN/NOTIFY daemon
        roda g model user --plural=people      # model + spec + create_<plural>
        roda g migration add_email_to_users    # empty migration scaffold
        roda g route user                      # route + index/show views + spec
        roda g upload document                 # protected-upload flow for a resource
    DESC
    subcommand 'generate', Generate

    desc 'version', 'Print roda-gen version'
    def version = puts(RodaGen::VERSION)
    map %w[-v --version] => :version
  end
end
