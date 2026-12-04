# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CountryCallingCode do
  it 'persists one row per country and reads back the calling code + trunk' do
    row = described_class['SE']
    expect(row.calling_code).to eq('46')
    expect(row.trunc_code).to eq('0')
  end
end
