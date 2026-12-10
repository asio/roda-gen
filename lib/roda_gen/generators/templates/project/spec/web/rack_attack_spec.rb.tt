# frozen_string_literal: true

require 'spec_helper'
require 'rack/attack'

# Rack::Attack is configure :production gated, but AUTH_POST_PATHS and Rack::Attack.auth_post? are
# defined at file load and reachable in test
RSpec.describe 'Rack::Attack auth-throttle matcher' do
  def synthetic(path, method: 'POST')
    env = Rack::MockRequest.env_for(path, method: method)
    Rack::Attack::Request.new(env)
  end

  describe '.auth_post?' do
    it 'matches a bare /account/login POST' do
      expect(Rack::Attack.auth_post?(synthetic('/account/login'))).to be true
    end

    it 'matches a locale-prefixed /sv/account/login POST' do
      expect(Rack::Attack.auth_post?(synthetic('/sv/account/login'))).to be true
    end

    it 'matches /account/recovery-auth' do
      expect(Rack::Attack.auth_post?(synthetic('/account/recovery-auth'))).to be true
    end

    it 'matches /account/otp-auth under a locale prefix' do
      expect(Rack::Attack.auth_post?(synthetic('/en/account/otp-auth'))).to be true
    end

    # Session-protected routes belong on the throttle list too, session theft + spray hits them
    %w[
      /account/change-password
      /account/change-login
      /account/close-account
      /account/confirm-password
      /account/otp-setup
      /account/otp-disable
      /account/recovery-codes
    ].each do |path|
      it "matches #{path}" do
        expect(Rack::Attack.auth_post?(synthetic(path))).to be true
      end
    end

    it 'does not match GETs to credential paths' do
      expect(Rack::Attack.auth_post?(synthetic('/account/login', method: 'GET'))).to be false
    end

    it 'does not match non-credential paths' do
      expect(Rack::Attack.auth_post?(synthetic('/legal/privacy'))).to be false
    end
  end

  describe 'AUTH_POST_PATHS' do
    # A new credential-bearing Rodauth path goes in AUTH_POST_PATHS in 25_rack_attack.rb and in this list
    it 'covers every Rodauth feature-enabled credential POST' do # rubocop:disable RSpec/ExampleLength -- literal expected array dominates the line count
      expect(AUTH_POST_PATHS).to match_array(%w[
                                               /account/login
                                               /account/create-account
                                               /account/confirm-password
                                               /account/change-password
                                               /account/change-login
                                               /account/close-account
                                               /account/reset-password-request
                                               /account/reset-password
                                               /account/verify-account
                                               /account/verify-account-resend
                                               /account/verify-login-change
                                               /account/unlock-account-request
                                               /account/unlock-account
                                               /account/otp-setup
                                               /account/otp-auth
                                               /account/otp-disable
                                               /account/otp-unlock
                                               /account/recovery-codes
                                               /account/recovery-auth
                                               /account/webauthn-login
                                               /account/webauthn-auth
                                               /account/webauthn-setup
                                               /account/webauthn-remove
                                               /account/multifactor-disable
                                               /account/gdpr/erase
                                             ])
    end
  end

  describe '.auth_login_param' do
    def json_request(body)
      env = Rack::MockRequest.env_for('/account/login', method: 'POST',
                                                        'CONTENT_TYPE' => 'application/json', input: body)
      Rack::Attack::Request.new(env)
    end

    it 'reads and normalises the login from a form body' do
      env = Rack::MockRequest.env_for('/account/login', method: 'POST', params: { 'login' => ' User@X.se ' })
      expect(Rack::Attack.auth_login_param(Rack::Attack::Request.new(env))).to eq('user@x.se')
    end

    it 'reads the login from a JSON body and rewinds it for the app' do
      request = json_request('{"login":"User@X.se","password":"p"}')
      expect(Rack::Attack.auth_login_param(request)).to eq('user@x.se')
      expect(request.body.read).to include('User@X.se')
    end

    it 'buckets malformed JSON under the shared sentinel' do
      expect(Rack::Attack.auth_login_param(json_request('{nope'))).to eq('invalid')
    end

    it 'buckets a body padded past the read cap under the shared sentinel' do
      padded = %({"login":"user@x.se","password":"p","pad":"#{'x' * 17_000}"})
      expect(Rack::Attack.auth_login_param(json_request(padded))).to eq('invalid')
    end

    it 'answers nil when no login is present' do
      env = Rack::MockRequest.env_for('/account/login', method: 'POST')
      expect(Rack::Attack.auth_login_param(Rack::Attack::Request.new(env))).to be_nil
    end
  end
end
