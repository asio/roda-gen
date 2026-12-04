# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Currency do
  it 'persists and reads back by alpha-3 iso_code' do
    expect(described_class['SEK'].name).to eq('Kronor')
  end
end
