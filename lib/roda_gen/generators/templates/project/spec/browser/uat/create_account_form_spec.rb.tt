# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'UAT: create-account form chain JS' do
  it 'auto-selects the preferred language and first time zone when country changes' do
    visit '/account/create-account'

    select 'Sweden', from: 'country'

    expect(find('select[name="language"]').value).to eq('sv')
    expect(find('select[name="time_zone"]').value).to eq('Europe/Stockholm')
  end

  it 're-syncs when the country changes a second time' do
    visit '/account/create-account'

    select 'Sweden', from: 'country'
    expect(find('select[name="language"]').value).to eq('sv')

    select 'France', from: 'country'

    expect(find('select[name="language"]').value).to eq('fr')
    expect(find('select[name="time_zone"]').value).to eq('Europe/Paris')
  end
end
