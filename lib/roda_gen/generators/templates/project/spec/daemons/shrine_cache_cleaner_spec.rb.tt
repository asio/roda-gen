# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'shrine/storage/file_system'
require_relative '../../lib/daemon/shrine_cache_cleaner'

RSpec.describe Daemons::ShrineCacheCleaner do
  let(:logger) { instance_double(Logger, info: nil) }

  # The suite runs on Memory storages, the cleaner's mtime sweep is
  # FileSystem-only, so this spec stands up real directories
  around do |example|
    original = Shrine.storages
    Dir.mktmpdir do |dir|
      Shrine.storages = %i[cache store trash].to_h do |key|
        [key, Shrine::Storage::FileSystem.new(dir, prefix: key.to_s)]
      end
      example.run
    ensure
      Shrine.storages = original
    end
  end

  def plant(storage_key, id, age_seconds)
    storage = Shrine.storages[storage_key]
    storage.upload(StringIO.new('x'), id)
    storage.path(id).tap { |path| FileUtils.touch(path, mtime: Time.now - age_seconds) }
  end

  it 'sweeps cache and trash past the retention window and keeps younger files' do
    old_cache = plant(:cache, 'old-cache.txt', 120)
    old_trash = plant(:trash, 'store/old-trash.txt', 120)
    fresh     = plant(:trash, 'store/fresh.txt', 0)

    described_class.cleanup!(retention_seconds: 60, logger: logger)

    expect(old_cache.exist?).to be(false)
    expect(old_trash.exist?).to be(false)
    expect(fresh.exist?).to be(true)
  end
end
