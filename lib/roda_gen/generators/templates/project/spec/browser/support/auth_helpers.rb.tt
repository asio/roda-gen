# frozen_string_literal: true

module BrowserAuthHelpers
  DEFAULT_PASSWORD = 'correct horse battery staple'

  # URLs locked to /en/ so the labels stay English. Selecting Sweden fires the chain JS that auto-picks
  # Swedish, pass language: 'en' when later assertions rely on English Rodauth button text
  def sign_up(email:, password: DEFAULT_PASSWORD, country: 'Sweden', language: nil, **overrides)
    fields = default_profile_fields.merge(overrides)
    visit '/en/account/create-account'
    fill_in 'login',            with: email
    fill_in 'password',         with: password
    fill_in 'password-confirm', with: password if has_field?('password-confirm')
    fields.each { |name, value| fill_in name.to_s, with: value }
    select country, from: 'country'
    if language
      # Options are grouped by country, so both label and value match several nodes. select_option on
      # any matching option sets the parent select's value, which is all the server reads
      first("select[name=\"language\"] option[value=\"#{language}\"]").select_option
    end
    click_button 'Create Account'
  end

  # Unverified to Verified without the verify-account mail link
  def verify(account)
    account.update(status_id: 2)
    DB[:account_verification_keys].where(id: account.id).delete
  end

  # webauthn_login makes every login two-phase, the password field only exists on
  # the second page
  def log_in(email:, password: DEFAULT_PASSWORD)
    visit '/en/account/login'
    fill_in 'login', with: email
    click_button 'Login'
    fill_in 'password', with: password
    click_button 'Login'
  end

  def log_out
    visit '/en/account/logout'
    click_button 'Logout' if has_button?('Logout')
  end

  def sign_up_and_verify(email:, password: DEFAULT_PASSWORD, **overrides)
    sign_up(email: email, password: password, **overrides)
    account = Account.first(email: email)
    verify(account)
    account
  end

  def sign_up_and_log_in(email: Faker::Internet.email(name: "browser-#{SecureRandom.hex(4)}"),
                         password: DEFAULT_PASSWORD,
                         **overrides)
    account = sign_up_and_verify(email: email, password: password, **overrides)
    log_in(email: email, password: password)
    account
  end

  private

  # personnummer is column-unique, reusing it would 23505 on the second signup
  def default_profile_fields
    {
      first_name:               Faker::Name.first_name,
      last_name:                Faker::Name.last_name,
      address:                  Faker::Address.street_address,
      postal_code:              Faker::Address.zip_code,
      city:                     Faker::Address.city,
      mobile_number:            Faker::PhoneNumber.cell_phone,
      personal_identity_number: Faker::IDNumber.swedish_personal_identity_number
    }
  end
end
