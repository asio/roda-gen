# frozen_string_literal: true

require 'spec_helper'
require 'rotp'

# otp_interval is 1 second in test (57_rodauth.rb), so the 1.2s sleeps cross the last_use + otp_interval
# replay-protection window
RSpec.describe 'OTP audit emissions' do
  let(:email)    { Faker::Internet.email(name: "otp-#{SecureRandom.hex(4)}") }
  let(:password) { 'correct horse battery staple' }

  def setup_otp
    # The setup form carries the secret Rodauth pre-generated for this user
    get '/account/otp-setup'
    follow_redirect! while last_response.redirect?
    body = last_response.body
    secret     = body[/name="otp_secret"\s+value="([^"]+)"/, 1]
    raw_secret = body[/name="otp_raw_secret"\s+value="([^"]+)"/, 1]
    csrf       = body[/name="_csrf"\s+value="([^"]+)"/, 1]
    post last_request.path,
         '_csrf'          => csrf,
         'otp_secret'     => secret,
         'otp_raw_secret' => raw_secret,
         'otp'            => ROTP::TOTP.new(secret, interval: 1).now,
         'password'       => password
    secret
  end

  def submit_otp_auth(secret)
    sleep 1.2 # past otp_interval so last_use guard doesn't reject
    get '/account/otp-auth'
    follow_redirect! while last_response.redirect?
    csrf = last_response.body[/name="_csrf"\s+value="([^"]+)"/, 1]
    post last_request.path,
         '_csrf' => csrf,
         'otp'   => ROTP::TOTP.new(secret, interval: 1).now
  end

  def login_audit_count(account_id, code, status: :success)
    ADMIN_DB[Sequel[:audit_log][:audit_log]].where(
      action_id: AuditAction.id_for!(code),
      actor_id:  account_id,
      status_id: AuditStatus.id_for!(status)
    ).count
  end

  it 'user.otp.setup — fired when /otp-setup is submitted with a valid code' do
    sign_up(email: email, password: password)
    verify(Account.first(email: email))
    log_in(email: email, password: password)
    setup_otp
    expect(last_audit('user.otp.setup', actor_label: email)).not_to be_nil
  end

  it 'user.otp.auth — fired when /otp-auth is submitted with a valid code after relogin' do
    sign_up(email: email, password: password)
    verify(Account.first(email: email))
    log_in(email: email, password: password)
    secret = setup_otp
    post_csrf('/account/logout')
    post_csrf('/account/login', 'login' => email, 'password' => password)
    submit_otp_auth(secret)
    expect(last_audit('user.otp.auth', actor_label: email)).not_to be_nil
  end

  it 'user.recovery_codes.add — fired when /recovery-codes generates a fresh set' do
    sign_up(email: email, password: password)
    verify(Account.first(email: email))
    log_in(email: email, password: password)
    setup_otp
    # add=1 plus the password mints a fresh batch, the audit hook reads only the count, never the codes
    post_csrf('/account/recovery-codes', 'password' => password, 'add' => '1')
    expect(last_audit('user.recovery_codes.add', actor_label: email)).not_to be_nil
  end

  # rubocop:disable-next RSpec/ExampleLength -- end-to-end recovery-code flow needs the full setup chain
  it 'user.recovery_codes.auth — fired when /recovery-auth is submitted with a valid code' do
    sign_up(email: email, password: password)
    account = Account.first(email: email)
    verify(account)
    log_in(email: email, password: password)
    setup_otp
    # Codes are stored plaintext in account_recovery_codes(id, code), single-use
    post_csrf('/account/recovery-codes', 'password' => password, 'add' => '1')
    code = DB[:account_recovery_codes].where(id: account.id).get(:code)

    post_csrf('/account/logout')
    post_csrf('/account/login', 'login' => email, 'password' => password)
    # Rodauth's recovery_codes_param is recovery-code, not the column name code
    post_csrf('/account/recovery-auth', 'recovery-code' => code)

    expect(last_audit('user.recovery_codes.auth', actor_label: email)).not_to be_nil
    # The shared 2FA hook must not mislabel this as an OTP auth. Scoped to this account since the
    # earlier user.otp.auth example left a row
    otp_auth = ADMIN_DB[Sequel[:audit_log][:audit_log]]
               .where(action_id: AuditAction.id_for!('user.otp.auth'), actor_id: account.id)
               .first
    expect(otp_auth).to be_nil
  end

  it 'user.otp.disable — fired when /otp-disable is submitted with a valid password' do
    sign_up(email: email, password: password)
    verify(Account.first(email: email))
    log_in(email: email, password: password)
    secret = setup_otp
    # Rodauth gates /otp-disable on being two-factor-authenticated
    post_csrf('/account/logout')
    post_csrf('/account/login', 'login' => email, 'password' => password)
    submit_otp_auth(secret)
    post_csrf('/account/otp-disable', 'password' => password)
    expect(last_audit('user.otp.disable', actor_label: email)).not_to be_nil
  end

  # user.login is deferred to after_two_factor_authentication for 2FA accounts, otherwise password-only
  # auth that never completed 2FA would read as a full session in incident queries
  it 'user.password.auth fires on password success regardless of 2FA state' do
    sign_up(email: email, password: password)
    account = Account.first(email: email)
    verify(account)

    baseline = login_audit_count(account.id, 'user.password.auth')
    log_in(email: email, password: password)
    expect(login_audit_count(account.id, 'user.password.auth')).to eq(baseline + 1)
  end

  # rubocop:disable-next RSpec/ExampleLength -- end-to-end 2FA flow needs full setup chain
  it 'user.login is deferred until 2FA completes' do
    sign_up(email: email, password: password)
    account = Account.first(email: email)
    verify(account)
    log_in(email: email, password: password) # no 2FA yet, user.login fires
    secret = setup_otp
    post_csrf('/account/logout')

    baseline_login = login_audit_count(account.id, 'user.login')
    baseline_pwd   = login_audit_count(account.id, 'user.password.auth')

    # Password only, 2FA not yet submitted
    post_csrf('/account/login', 'login' => email, 'password' => password)
    expect(login_audit_count(account.id, 'user.password.auth')).to eq(baseline_pwd + 1)
    expect(login_audit_count(account.id, 'user.login')).to eq(baseline_login)

    # user.login lands now
    submit_otp_auth(secret)
    expect(login_audit_count(account.id, 'user.login')).to eq(baseline_login + 1)
  end
end
