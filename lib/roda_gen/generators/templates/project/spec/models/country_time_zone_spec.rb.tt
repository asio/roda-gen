# frozen_string_literal: true

require 'spec_helper'

RSpec.describe CountryTimeZone do
  it 'persists and reads back by IANA time zone name' do
    expect(described_class['Europe/Stockholm'].country).to eq('SE')
  end
end
