# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Language do
  let(:language) { described_class['sv'] }

  it 'persists and looks up by alpha-2 iso_code' do
    expect(language.name).to eq('Swedish')
  end

  it 'reaches countries via country_languages' do
    expect(language.countries.map(&:iso_code)).to include('SE')
  end
end
