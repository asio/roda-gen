# frozen_string_literal: true

require 'spec_helper'

# FI ships four seeded exit codes, the most diverse set in the seed file
RSpec.describe CountryExitCode do
  it 'allows multiple exit codes per country (composite PK)' do
    expect(described_class.where(country: 'FI').count).to be > 1
  end
end
