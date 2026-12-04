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
      def next_migration_filename(stem)
        existing = Dir[File.join(@context.root, 'db/migrate/*.rb')]
                   .map { |f| File.basename(f) }
                   .map { |b| (b[/^(\d+)_/, 1] || '0').to_i }
        next_num = (existing.max || 0) + 1
        format('%03d_%s', next_num, stem)
      end
    end
  end
end
