# frozen_string_literal: true

require 'spec_helper'

UUID_RE = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

RSpec.describe 'X-Request-Id middleware' do
  it 'mints a UUID when the client did not send X-Request-Id' do
    get '/heartbeat/live'
    expect(last_response.headers['X-Request-Id']).to match(UUID_RE)
  end

  it 'passes a sane inbound id through unchanged (printable ASCII, within length cap)' do
    inbound = 'abc-123-from-caddy'
    header 'X-Request-Id', inbound
    get '/heartbeat/live'
    expect(last_response.headers['X-Request-Id']).to eq(inbound)
  end

  it 'strips non-printable bytes from an inbound id' do
    header 'X-Request-Id', "abc\x00\x01def"
    get '/heartbeat/live'
    expect(last_response.headers['X-Request-Id']).to eq('abcdef')
  end

  it 'truncates an over-long inbound id to 64 chars' do
    header 'X-Request-Id', 'a' * 200
    get '/heartbeat/live'
    expect(last_response.headers['X-Request-Id'].length).to eq(64)
  end

  it 'replaces an empty / all-bad inbound id with a fresh UUID' do
    header 'X-Request-Id', "\x00\x01"
    get '/heartbeat/live'
    expect(last_response.headers['X-Request-Id']).to match(UUID_RE)
  end

  # Regression, a non-UUID X-Request-Id crashed the audit insert on PG type-cast for known accounts (failed
  # login audits) but never reached it for unknown ones, a 500 vs 401 split
  describe 'no longer an account-enumeration oracle' do
    let(:email) { Faker::Internet.email(name: "exists-#{SecureRandom.hex(4)}") }
    let(:password) { 'correct horse battery staple' }

    before do
      sign_up(email: email, password: password)
      verify(Account.first(email: email))
    end

    it 'returns matching statuses for known vs unknown logins when X-Request-Id is malformed' do
      header 'X-Request-Id', 'abc-123-from-caddy'
      log_in(email: email, password: 'wrong')
      known_status = last_response.status

      header 'X-Request-Id', 'abc-123-from-caddy'
      log_in(email: Faker::Internet.email(name: "unknown-#{SecureRandom.hex(4)}"), password: 'wrong')
      unknown_status = last_response.status

      expect(known_status).to eq(unknown_status)
      expect(known_status).not_to eq(500)
    end
  end
end
