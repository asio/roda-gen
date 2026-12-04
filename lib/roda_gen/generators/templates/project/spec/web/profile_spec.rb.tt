# frozen_string_literal: true

require 'spec_helper'

RSpec.describe '/account/profile' do
  let!(:account) { sign_up_and_log_in }

  describe 'GET' do
    it 'renders the form populated from the signed-in account profile' do
      get '/account/profile'
      follow_redirect! while last_response.redirect?
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include(account.profile.first_name)
      expect(last_response.body).to include(%(name="mobile_number"))
    end
  end

  describe 'POST validation failure' do
    # canon_phone_number strips '()' to '', so validates_presence fires
    def post_rejected_mobile
      profile = account.profile
      post_csrf('/account/profile',
                'first_name'    => profile.first_name,
                'last_name'     => profile.last_name,
                'address'       => profile.address,
                'postal_code'   => profile.postal_code,
                'city'          => profile.city,
                'country'       => profile.country,
                'language'      => profile.language,
                'time_zone'     => profile.time_zone,
                'mobile_number' => '()')
    end

    it 'renders the inline error message + aria wiring under the rejected input' do
      post_rejected_mobile
      expect(last_response.status).to eq(200)
      expect(last_response.body).to match(%r{<p id="field-error-mobile_number"[^>]*>[^<]+</p>})
      expect(last_response.body).to include('aria-describedby="field-error-mobile_number"')
      expect(last_response.body).to include('aria-invalid="true"')
    end

    it 'renders the top-of-form summary linking to the rejected input and leaves state unchanged' do
      original_mobile = account.profile.mobile_number
      post_rejected_mobile
      expect(last_response.body).to match(/role="alert".*?<a class="link" href="#field-mobile_number">/m)
      expect(account.profile.reload.mobile_number).to eq(original_mobile)
    end

    it 'does not render the summary block when there are no errors' do
      get '/account/profile'
      follow_redirect! while last_response.redirect?
      expect(last_response.body).not_to include('role="alert"')
    end
  end

  describe 'POST success paths' do
    # Truthy branch of the optional.call('gender') lambda in routes/profile.rb, the other specs hit blank-to-nil
    it 'persists a non-empty gender selection' do # rubocop:disable RSpec/ExampleLength -- 9-field POST + assertion needs the room
      profile = account.profile
      post_csrf('/account/profile',
                'first_name'    => profile.first_name,
                'last_name'     => profile.last_name,
                'address'       => profile.address,
                'postal_code'   => profile.postal_code,
                'city'          => profile.city,
                'country'       => profile.country,
                'language'      => profile.language,
                'time_zone'     => profile.time_zone,
                'mobile_number' => profile.mobile_number,
                'gender'        => 'male')
      expect(last_response.status).to eq(302)
      expect(profile.reload.gender).to eq('male')
    end

    it 'skips the audit insert when the POST matches the current state (no-op)' do # rubocop:disable RSpec/ExampleLength -- 9-field POST + before/after audit-count compare needs the room
      profile = account.profile
      audit_count_before = ADMIN_DB[Sequel[:audit_log][:audit_log]]
                           .where(actor_id: account.id, action_id: AuditAction.id_for!('user.profile.update'))
                           .count
      post_csrf('/account/profile',
                'first_name'    => profile.first_name,
                'last_name'     => profile.last_name,
                'address'       => profile.address,
                'postal_code'   => profile.postal_code,
                'city'          => profile.city,
                'country'       => profile.country,
                'language'      => profile.language,
                'time_zone'     => profile.time_zone,
                'mobile_number' => profile.mobile_number)
      expect(last_response.status).to eq(302)
      audit_count_after = ADMIN_DB[Sequel[:audit_log][:audit_log]]
                          .where(actor_id: account.id, action_id: AuditAction.id_for!('user.profile.update'))
                          .count
      expect(audit_count_after).to eq(audit_count_before)
    end
  end
end
