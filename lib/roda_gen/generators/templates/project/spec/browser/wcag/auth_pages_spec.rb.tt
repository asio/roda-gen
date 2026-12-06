# frozen_string_literal: true

require_relative '../spec_helper'

RSpec.describe 'WCAG: Rodauth pages' do
  describe 'GET /create-account' do
    it 'has no axe violations' do
      visit '/account/create-account'
      expect(page).to be_axe_clean
    end
  end

  describe 'GET /login' do
    it 'has no axe violations' do
      visit '/account/login'
      expect(page).to be_axe_clean
    end
  end

  describe 'GET /reset-password-request' do
    it 'has no axe violations' do
      visit '/account/reset-password-request'
      expect(page).to be_axe_clean
    end
  end

  # URLs locked to /en/, locale_kit's user_locale_resolver switches to the profile language once the session
  # carries account_id and the login form would render in Swedish, breaking click_button 'Login'
  describe 'GET /account/profile (authenticated)' do
    it 'has no axe violations' do
      email    = Faker::Internet.email(name: "wcag-#{SecureRandom.hex(4)}")
      password = 'correct horse battery staple'

      visit '/en/account/create-account'
      fill_in 'login',                      with: email
      fill_in 'password',                   with: password
      fill_in 'password-confirm',           with: password if has_field?('password-confirm')
      fill_in 'first_name',                 with: 'WCAG'
      fill_in 'last_name',                  with: 'Tester'
      fill_in 'address',                    with: '1 Test St'
      fill_in 'postal_code',                with: '12345'
      fill_in 'city',                       with: 'Stockholm'
      select  'Sweden',                     from: 'country'
      fill_in 'mobile_number',              with: '+46709876543'
      fill_in 'personal_identity_number',   with: Faker::IDNumber.swedish_personal_identity_number
      click_button 'Create Account'

      account = Account.first(email: email)
      account.update(status_id: 2)
      DB[:account_verification_keys].where(id: account.id).delete

      # webauthn_login makes the login two-phase, the password field is on page two
      visit '/en/account/login'
      fill_in 'login', with: email
      click_button 'Login'
      fill_in 'password', with: password
      click_button 'Login'

      visit '/en/account/profile'
      expect(page).to be_axe_clean
    end
  end
end
