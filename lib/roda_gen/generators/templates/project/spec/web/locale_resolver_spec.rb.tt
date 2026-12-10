# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'LocaleKit user_locale_resolver' do
  let(:email)    { Faker::Internet.email(name: "locale-#{SecureRandom.hex(4)}") }
  let(:password) { 'correct horse battery staple' }

  it 'redirects an authenticated request to the profile language prefix' do
    sign_up(email: email, password: password) # profile_params defaults country: SE, language: sv
    verify(Account.first(email: email))
    log_in(email: email, password: password)
    # /legal is translated content and carries a locale prefix, unlike the excluded_paths routes
    get '/legal/contact'
    expect(last_response).to be_redirect
    expect(last_response.location).to match(%r{/sv/legal/contact\z})
  end

  it 'falls back to the configured default locale (en) for an anonymous request' do
    get '/legal/contact'
    expect(last_response).to be_redirect
    expect(last_response.location).to match(%r{/en/legal/contact\z})
  end

  # A redirected /service-worker.js fails SW registration and breaks Web Push. Both paths are in LocaleKit's
  # excluded_paths and .js/.txt are not type_routing formats, so :public serves them intact
  it 'serves public/ static files directly, without a locale redirect' do
    get '/service-worker.js'
    expect(last_response.status).to eq(200)

    get '/robots.txt'
    expect(last_response.status).to eq(200)
  end

  # Pinned in 51_locale_kit.rb whatever the gem's default: detection on an
  # excluded path would run user_locale_resolver (a DB read) per asset request
  it 'keeps detection off on excluded paths' do
    expect(LocaleKit.configuration.detect_on_excluded_paths).to be false
  end
end
