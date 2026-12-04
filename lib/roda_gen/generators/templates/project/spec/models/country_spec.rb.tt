# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Country do
  let(:country) { described_class['SE'] }

  it 'persists and looks up by alpha-2 iso_code' do
    expect(country.name).to eq('Sweden')
  end

  describe 'associations' do
    it 'reaches languages via country_languages' do
      expect(country.languages.map(&:iso_code)).to include('sv', 'tru')
    end

    it 'reaches its country_time_zones' do
      expect(country.country_time_zones.map(&:time_zone)).to include('Europe/Stockholm')
    end

    it 'reaches its calling code (one_to_one)' do
      expect(country.country_calling_code.calling_code).to eq('46')
    end

    it 'reaches its exit codes' do
      expect(country.country_exit_codes.map(&:exit_code)).to include('00')
    end
  end
end
