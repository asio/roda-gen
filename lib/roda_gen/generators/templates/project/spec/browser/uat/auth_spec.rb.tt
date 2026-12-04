# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'UAT: authentication flow' do
  let(:email)    { "uat-#{SecureRandom.hex(4)}@example.com" }
  let(:password) { 'correct horse battery staple' }

  it 'signs up, verifies, logs in, logs out' do
    account = sign_up_and_log_in(email: email, password: password, first_name: 'UAT')
    expect(page).to have_current_path('/', ignore_query: true)
      .or have_no_text('Login') # adjust to your landing route

    visit '/en/account/profile'
    expect(page).to have_field('first_name', with: 'UAT')
    fill_in 'first_name', with: 'Updated'
    fill_in 'city',       with: 'Göteborg'
    click_button 'Save profile'
    expect(account.reload.profile.first_name).to eq('Updated')
    expect(account.profile.city).to eq('Göteborg')

    log_out
    expect(DB[:account_active_session_keys].where(account_id: account.id).count).to eq(0)
  end
end
