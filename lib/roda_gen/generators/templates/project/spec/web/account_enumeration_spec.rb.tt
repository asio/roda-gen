# frozen_string_literal: true

require 'spec_helper'

# The user-facing answer must never say whether an email has an account, the
# audit log must keep the true reason
RSpec.describe 'account enumeration resistance' do
  let(:email)    { Faker::Internet.email(name: "enum-#{SecureRandom.hex(4)}") }
  let(:password) { 'correct horse battery staple' }
  let(:generic)  { 'invalid login or password' }

  def expire_verification_grace(account)
    DB[:account_verification_keys].where(id: account.id)
                                  .update(requested_at: Time.now - (14 * 86_400))
  end

  describe 'POST /account/login' do
    it 'answers an unknown email and a wrong password identically' do
      sign_up(email: email, password: password)
      verify(Account.first(email: email))
      clear_cookies

      post_csrf('/account/login', 'login' => "missing-#{email}", 'password' => password)
      unknown_status = last_response.status
      expect(last_response.body).to include(generic)
      expect(last_response.body).not_to include('no matching login')

      clear_cookies
      post_csrf('/account/login', 'login' => email, 'password' => 'wrong horse wrong battery')
      expect(last_response.status).to eq(unknown_status)
      expect(last_response.body).to include(generic)
      expect(last_response.body).not_to include('invalid password')
    end

    it 'answers an unverified account past its grace period with the same error' do
      sign_up(email: email, password: password)
      expire_verification_grace(Account.first(email: email))
      clear_cookies

      post_csrf('/account/login', 'login' => email, 'password' => password)
      expect(last_response.body).to include(generic)
      expect(last_response.body).not_to include('awaiting verification')
    end

    it 'lists the resend-verification link whatever login was submitted' do
      get '/account/login'
      follow_redirect! while last_response.redirect?
      expect(last_response.body).to include('verify-account-resend')

      post_csrf('/account/login', 'login' => "missing-#{email}", 'password' => password)
      expect(last_response.body).to include('verify-account-resend')
    end

    it 'audits an unknown email with the submitted login as actor_label' do
      post_csrf('/account/login', 'login' => "missing-#{email}", 'password' => password)
      row = last_audit('user.login', status: :failure, actor_label: "missing-#{email}")
      expect(row[:payload]['reason']).to eq('no_matching_login')
      expect(row[:actor_id]).to be_nil
    end

    it 'audits an unverified login attempt with its true reason' do
      sign_up(email: email, password: password)
      account = Account.first(email: email)
      expire_verification_grace(account)
      clear_cookies

      post_csrf('/account/login', 'login' => email, 'password' => password)
      row = last_audit('user.login', status: :failure, actor_id: account.id)
      expect(row[:payload]['reason']).to eq('unverified')
    end

    it 'audits a wrong password with its true reason' do
      account = sign_up_and_log_in(email: email, password: password)
      clear_cookies

      post_csrf('/account/login', 'login' => email, 'password' => 'wrong horse wrong battery')
      row = last_audit('user.login', status: :failure, actor_id: account.id)
      expect(row[:payload]['reason']).to eq('invalid_password')
    end
  end

  describe 'POST /account/reset-password-request' do
    before do
      sign_up(email: email, password: password)
      verify(Account.first(email: email))
      clear_cookies
    end

    it 'answers an unknown email exactly like a known one and sends nothing' do
      post_csrf('/account/reset-password-request', 'login' => email)
      known = [last_response.status, last_response.location]

      Mail::TestMailer.deliveries.clear
      clear_cookies
      post_csrf('/account/reset-password-request', 'login' => "missing-#{email}")
      expect([last_response.status, last_response.location]).to eq(known)
      expect(Mail::TestMailer.deliveries).to be_empty
    end

    it 'claims success again while the first email is still fresh, without resending' do
      post_csrf('/account/reset-password-request', 'login' => email)
      first = [last_response.status, last_response.location]
      Mail::TestMailer.deliveries.clear

      post_csrf('/account/reset-password-request', 'login' => email)
      expect([last_response.status, last_response.location]).to eq(first)
      expect(Mail::TestMailer.deliveries).to be_empty
    end
  end

  describe 'POST /account/verify-account-resend' do
    it 'claims success for unknown and for already-verified emails and sends nothing' do
      sign_up(email: email, password: password)
      verify(Account.first(email: email))
      clear_cookies
      Mail::TestMailer.deliveries.clear

      ["missing-#{email}", email].each do |login|
        post_csrf('/account/verify-account-resend', 'login' => login)
        expect(last_response.status).to eq(302)
      end
      expect(Mail::TestMailer.deliveries).to be_empty
    end

    it 'still resends for a genuinely unverified account once the first mail has aged' do
      sign_up(email: email, password: password)
      # Signup mailed moments ago, age it past verify_account_skip_resend_email_within
      DB[:account_verification_keys].where(id: Account.first(email: email).id)
                                    .update(email_last_sent: Time.now - 3600)
      clear_cookies
      Mail::TestMailer.deliveries.clear

      post_csrf('/account/verify-account-resend', 'login' => email)
      expect(Mail::TestMailer.deliveries.size).to eq(1)
      expect(Mail::TestMailer.deliveries.last.to).to include(email)
    end
  end
end
