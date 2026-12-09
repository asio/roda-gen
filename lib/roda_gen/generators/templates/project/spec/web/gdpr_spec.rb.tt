# frozen_string_literal: true

require 'spec_helper'

RSpec.describe '/account/gdpr' do
  it 'requires authentication' do
    get '/account/gdpr'
    follow_redirect! while last_response.redirect?
    expect(last_request.path).to include('login')
  end

  describe 'signed in' do
    let(:password) { 'correct horse battery staple' }
    let!(:account) { sign_up_and_log_in(password: password) }

    it 'queues an export request and audits it' do
      expect { post_csrf('/account/gdpr/export') }
        .to change { GdprRequest.where(type: 'export', account_id: account.id).count }.by(1)
      expect(last_response.status).to eq(302)
      expect(last_audit('user.data.export', actor_id: account.id)).not_to be_nil
    end

    it 'queues an erasure, closes the account, logs out, and lands on /data-erased' do
      get '/account/gdpr'
      follow_redirect! while last_response.redirect?
      # Export form first, erase form second in index.erb
      token = last_response.body.scan(/name="_csrf"\s+value="([^"]+)"/).flatten[1]

      post '/account/gdpr/erase', 'confirm' => '1', 'password' => password, '_csrf' => token
      expect(last_response.location).to end_with('/data-erased')
      expect(account.refresh.status_id).to eq(3)
      expect(GdprRequest.where(type: 'erase', account_id: account.id).count).to eq(1)
      expect(last_audit('user.data.erase', actor_id: account.id)).not_to be_nil

      get '/account/profile'
      follow_redirect! while last_response.redirect?
      expect(last_request.path).to include('login')
    end

    it 'revokes every device session at erasure, not only the current one' do
      get '/account/gdpr'
      follow_redirect! while last_response.redirect?
      token = last_response.body.scan(/name="_csrf"\s+value="([^"]+)"/).flatten[1]

      expect { post '/account/gdpr/erase', 'confirm' => '1', 'password' => password, '_csrf' => token }
        .to change { DB[:account_active_session_keys].where(account_id: account.id).count }.to(0)
    end

    # The login just above put the session inside password_grace_period, exactly
    # the window the submit-time check exists for
    it 'rejects an erasure with a wrong password even within the grace period and audits it' do
      get '/account/gdpr'
      follow_redirect! while last_response.redirect?
      token = last_response.body.scan(/name="_csrf"\s+value="([^"]+)"/).flatten[1]

      post '/account/gdpr/erase', 'confirm' => '1', 'password' => 'not the password', '_csrf' => token
      expect(account.refresh.status_id).not_to eq(3)
      expect(GdprRequest.where(type: 'erase', account_id: account.id).count).to eq(0)
      row = last_audit('user.data.erase', status: :failure, actor_id: account.id)
      expect(row[:payload]['reason']).to eq('invalid_password')
    end

    it 'rejects an erasure without the confirmation checkbox' do
      get '/account/gdpr'
      follow_redirect! while last_response.redirect?
      token = last_response.body.scan(/name="_csrf"\s+value="([^"]+)"/).flatten[1]

      post '/account/gdpr/erase', '_csrf' => token
      expect(GdprRequest.where(type: 'erase', account_id: account.id).count).to eq(0)
      expect(account.refresh.status_id).not_to eq(3)
    end
  end

  it 'serves the public /data-erased confirmation without a session' do
    get '/data-erased'
    follow_redirect! while last_response.redirect?
    expect(last_response.status).to eq(200)
  end
end
