# frozen_string_literal: true

# Rack::Test keeps a per-example cookie jar, so the session set by log_in carries over the
# following requests in the same example
module AuthHelpers
  # GET first to mint a path-bound CSRF token, then POST to the path landed on since locale_kit
  # redirects bare /account/* GETs to /<locale>/account/* (POSTs are not redirected)
  def post_csrf(path, params = {})
    get path
    follow_redirect! while last_response.redirect?
    token = last_response.body[/name="_csrf"\s+value="([^"]+)"/, 1]
    post last_request.path, params.merge('_csrf' => token)
  end

  # country / language / time_zone stay hardcoded since they FK into seeded reference rows,
  # Faker::Address.country_code would emit codes that fail the constraint
  def profile_params(**overrides)
    {
      'first_name'               => Faker::Name.first_name,
      'last_name'                => Faker::Name.last_name,
      'address'                  => Faker::Address.street_address,
      'postal_code'              => Faker::Address.zip_code,
      'city'                     => Faker::Address.city,
      'country'                  => 'SE',
      'language'                 => 'sv',
      'time_zone'                => 'Europe/Stockholm',
      'mobile_number'            => Faker::PhoneNumber.cell_phone,
      'personal_identity_number' => Faker::IDNumber.swedish_personal_identity_number
    }.merge(overrides.transform_keys(&:to_s))
  end

  # Returns the POSTed params so callers can assert the saved row against them
  def sign_up(email:, password:, **overrides)
    params = profile_params(**overrides).merge(
      'login'            => email,
      'password'         => password,
      'password-confirm' => password
    )
    post_csrf('/account/create-account', params)
    params
  end

  # Unverified to Verified without the verify-account mail link
  def verify(account)
    account.update(status_id: 2)
    DB[:account_verification_keys].where(id: account.id).delete
  end

  def log_in(email:, password:)
    post_csrf('/account/login', 'login' => email, 'password' => password)
  end

  def sign_up_and_log_in(email: Faker::Internet.email(name: "spec-#{SecureRandom.hex(4)}"),
                         password: 'correct horse battery staple',
                         **overrides)
    sign_up(email: email, password: password, **overrides)
    account = Account.first(email: email)
    verify(account)
    log_in(email: email, password: password)
    account
  end
end
