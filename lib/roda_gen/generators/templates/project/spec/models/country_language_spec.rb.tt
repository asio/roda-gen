# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CountryLanguage do
  it 'allows multiple non-preferred languages per country' do
    expect(described_class.where(country: 'CH', preferred: false).count).to be >= 2
  end

  it 'allows exactly one preferred language per country' do
    expect(described_class.where(country: 'CH', preferred: true).count).to eq(1)
  end

  it 'rejects a second preferred row for the same country' do
    # SE already has sv preferred, so this trips the WHERE preferred = true partial unique index. Raises
    # before COMMIT, so no row persists across runs
    expect do
      described_class.create(country: 'SE', language: 'en', preferred: true)
    end.to raise_error(Sequel::UniqueConstraintViolation)
  end
end
