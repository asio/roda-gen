# frozen_string_literal: true

require 'spec_helper'

# cache is covered by the auth and browser specs rendering create-account.erb, reset! is the only
# call site no normal flow hits
RSpec.describe SignupFormData do
  describe '.reset!' do
    it 'clears the memoized cache so the next read re-runs the queries' do
      # Warm the cache
      described_class.countries
      first_cache = described_class.cache

      described_class.reset!
      second_cache = described_class.cache

      # Same content, fresh identity, so @cache was rebuilt and not returned from memo
      expect(second_cache).not_to equal(first_cache)
      expect(second_cache.keys).to eq(first_cache.keys)
    end
  end
end
