# frozen_string_literal: true

require 'spec_helper'
require_relative '../../lib/daemon/gdpr_worker'

RSpec.describe Daemons::GdprWorker do
  let(:logger) { instance_double(Logger, info: nil, error: nil) }
  let(:daemon) { described_class.new(db: DB, logger: logger) }

  # The worker drains every pending request by design; under rake test:all
  # earlier tiers share the database, so clear their leftovers or the
  # erasure example fulfills strangers' requests too
  before { GdprRequest.dataset.delete }

  def create_subject
    account = Account.create(email: Faker::Internet.email(name: "gdpr-#{SecureRandom.hex(4)}"), status_id: 2)
    AccountProfile.create(
      account_id: account.id,
      first_name: Faker::Name.first_name, last_name: Faker::Name.last_name,
      address: Faker::Address.street_address, postal_code: Faker::Address.zip_code,
      city: Faker::Address.city, country: 'SE', language: 'sv',
      time_zone: 'Europe/Stockholm', mobile_number: Faker::PhoneNumber.cell_phone,
      personal_identity_number: Faker::IDNumber.swedish_personal_identity_number
    )
    account
  end

  it 'exports an account without a profile using the default locale' do
    account = Account.create(email: Faker::Internet.email(name: "gdpr-#{SecureRandom.hex(4)}"), status_id: 2)
    request = GdprRequest.create(account_id: account.id, type: 'export')

    daemon.handle_gdpr_request(request.pk.to_s)

    mail = Mail::TestMailer.deliveries.last
    expect(JSON.parse(mail.attachments.first.decoded)['profile']).to be_nil
    expect(request.refresh.status).to eq('done')
  end

  it 'fulfills an export by emailing the data as a JSON attachment' do
    account = create_subject
    request = GdprRequest.create(account_id: account.id, type: 'export')

    daemon.handle_gdpr_request(request.pk.to_s)

    mail = Mail::TestMailer.deliveries.last
    expect(mail.attachments.first.filename).to end_with('.json')
    expect(JSON.parse(mail.attachments.first.decoded)['account']['email']).to eq(account.email)
    expect(request.refresh.status).to eq('done')
  end

  it 'fulfills an erasure, strips the profile, and emails a confirmation' do
    account = create_subject
    request = GdprRequest.create(account_id: account.id, type: 'erase')

    daemon.handle_gdpr_request(nil)

    expect(AccountProfile.where(account_id: account.id).count).to eq(0)
    expect(Mail::TestMailer.deliveries.size).to eq(1)
    expect(request.refresh.status).to eq('done')
  end

  it 'marks a request failed when fulfillment raises' do
    account = create_subject
    request = GdprRequest.create(account_id: account.id, type: 'export')
    allow(Gdpr).to receive(:export).and_raise('boom')

    daemon.handle_gdpr_request(nil)

    expect(request.refresh.status).to eq('failed')
    expect(request.refresh.error).to include('boom')
  end
end
