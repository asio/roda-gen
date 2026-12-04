# frozen_string_literal: true

require_relative '../spec_helper'
require 'rotp'

RSpec.describe 'UAT: OTP enable/login/disable lifecycle' do
  let(:email)    { "uat-otp-#{SecureRandom.hex(4)}@example.com" }
  let(:password) { 'correct horse battery staple' }

  def enable_otp
    visit '/en/account/otp-setup'
    user_key = find_field('otp_secret', type: 'hidden').value
    fill_in 'otp', with: ROTP::TOTP.new(user_key, interval: 1).now
    fill_in 'password', with: password if has_field?('password') # grace expired
    click_button 'Setup TOTP Authentication'
    user_key
  end

  def submit_otp_challenge(user_key)
    expect(page).to have_current_path(%r{/account/otp-auth\z}, ignore_query: true)
    # Rodauth's otp_update_last_use guard drops a code submitted within otp_interval of the previous use,
    # even a valid one. otp_interval is 1s in test (57_rodauth.rb)
    sleep 1.2
    fill_in 'otp', with: ROTP::TOTP.new(user_key, interval: 1).now
    click_button 'Authenticate Using TOTP'
  end

  def disable_all_two_factor
    visit '/en/account/multifactor-disable'
    fill_in 'password', with: password if has_field?('password')
    click_button 'Remove All Multifactor Authentication Methods'
  end

  it 'sign up → enable → logout → login w/ OTP → disable → login w/o OTP → re-enable → login w/ OTP' do
    # language: 'en' keeps Rodauth's button labels English, the test asserts on those exact strings
    account = sign_up_and_verify(email: email, password: password, language: 'en')

    log_in(email: email, password: password)
    first_user_key = enable_otp
    expect(DB[:account_otp_keys].where(id: account.id).count).to eq(1)

    log_out
    log_in(email: email, password: password)
    submit_otp_challenge(first_user_key)
    expect(page).to have_no_current_path(%r{/account/otp-auth\z}, ignore_query: true)

    # auto_remove_recovery_codes? true wipes any recovery codes too
    disable_all_two_factor
    expect(DB[:account_otp_keys].where(id: account.id).count).to       eq(0)
    expect(DB[:account_recovery_codes].where(id: account.id).count).to eq(0)

    # Without the uses_two_factor_authentication? guard in after_login every login would loop
    # /otp-auth to /multifactor-manage
    log_out
    log_in(email: email, password: password)
    expect(page).to have_no_current_path(%r{/account/otp-auth\z}, ignore_query: true)

    second_user_key = enable_otp
    expect(second_user_key).not_to eq(first_user_key)
    expect(DB[:account_otp_keys].where(id: account.id).count).to eq(1)

    log_out
    log_in(email: email, password: password)
    submit_otp_challenge(second_user_key)
    expect(page).to have_no_current_path(%r{/account/otp-auth\z}, ignore_query: true)
  end
end
