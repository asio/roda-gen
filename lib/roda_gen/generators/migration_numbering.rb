# frozen_string_literal: true

module RodaGen
  module Generators
    # Shared by every in-project generator that writes a new file under
    # db/migrate/. Inspects existing migration filenames and returns the
    # next sequential `NNN_<stem>` basename.
    #
    # The including generator must expose `@context` (a ProjectContext)
    # by the time this method is called.
    module MigrationNumbering
      # A re-run reuses the existing `NNN_<stem>.rb` filename, so --force
      # refreshes the migration in place instead of writing a duplicate
      # under the next number.
      def next_migration_filename(stem)
        basenames = Dir[File.join(@context.root, 'db/migrate/*.rb')]
                    .map { |f| File.basename(f) }

        existing = basenames.find { |b| b.match?(/\A\d+_#{Regexp.escape(stem)}\.rb\z/) }
        return existing.delete_suffix('.rb') if existing

        next_num = basenames.map { |b| (b[/^(\d+)_/, 1] || '0').to_i }.max.to_i + 1
        format('%03d_%s', next_num, stem)
      end
    end
  end
end
