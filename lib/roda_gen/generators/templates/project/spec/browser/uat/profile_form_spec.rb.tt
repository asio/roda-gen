# frozen_string_literal: true

require_relative '../spec_helper'

# app.js wires syncAll() to country.change only, on init it would clobber a saved language that
# differs from the country default on every page load
RSpec.describe 'UAT: /account/profile preserves saved selects on initial load' do
  it 'keeps the saved language when it differs from the country default' do
    email = Faker::Internet.email(name: "uat-#{SecureRandom.hex(4)}")
    # Sweden auto-picks sv, language: 'en' overrides it so the saved profile is SE + en
    sign_up_and_log_in(email: email, language: 'en')

    visit '/account/profile'

    expect(find('select[name="language"]').value).to eq('en')
  end
end
