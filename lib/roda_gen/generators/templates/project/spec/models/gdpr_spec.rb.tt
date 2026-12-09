# frozen_string_literal: true

require 'spec_helper'
require_relative '../../lib/gdpr'

RSpec.describe Gdpr do
  def create_subject(email: Faker::Internet.email(name: "gdpr-#{SecureRandom.hex(4)}"))
    account = Account.create(email: email, status_id: 2)
    create_profile(account.id)
    AccountRole.create(account_id: account.id, role_id: 'user')
    AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
    PushSubscription.create(account_id: account.id, endpoint: Faker::Internet.url,
                            p256dh: SecureRandom.base64(32), auth_key: SecureRandom.base64(16))
    AuditLog.record(action: 'user.login', actor_type: :user, actor_id: account.id, actor_label: email)
    account
  end

  def create_profile(account_id)
    AccountProfile.create(
      account_id: account_id,
      first_name: Faker::Name.first_name, last_name: Faker::Name.last_name,
      address: Faker::Address.street_address, postal_code: Faker::Address.zip_code,
      city: Faker::Address.city, country: 'SE', language: 'sv',
      time_zone: 'Europe/Stockholm', mobile_number: Faker::PhoneNumber.cell_phone,
      personal_identity_number: Faker::IDNumber.swedish_personal_identity_number
    )
  end

  describe '.export' do
    subject(:data) { described_class.export(account) }

    let(:account) do
      create_subject.tap do |a|
        AuditLog.record(action: 'user.login', actor_type: :user, actor_id: a.id, ip_address: '203.0.113.9')
      end
    end

    it 'includes the account, profile PII, roles, privileges, push, and audit trail', :aggregate_failures do
      expect(data[:account][:email]).to eq(account.email)
      expect(data[:profile][:personal_identity_number]).to eq(account.profile.personal_identity_number)
      expect(data[:roles]).to include('user')
      expect(data[:privileges]).to include('accounts.read')
      expect(data[:push_subscriptions].first[:endpoint]).to be_a(String)
      expect(data[:audit_events].map { |e| e[:action] }).to include('user.login')
      expect(data[:audit_events].map { |e| e[:ip_address] }).to include('203.0.113.9')
    end

    it 'nulls the IP on staff-impersonated rows, it is the staff member\'s, not the subject\'s' do
      staff = Account.create(email: Faker::Internet.email(name: "gdpr-staff-#{SecureRandom.hex(4)}"), status_id: 2)
      AuditLog.record(action: 'user.login', actor_type: :user, actor_id: account.id,
                      ip_address: '198.51.100.7', metadata: { impersonator_id: staff.id })

      row = data[:audit_events].find { |e| e[:impersonated] }
      expect(row).to include(ip_address: nil, impersonated: true)

      staff_row = described_class.export(staff)[:audit_events].first
      expect(staff_row).to include(ip_address: '198.51.100.7', impersonated: false)
    end
  end

  describe '.erase!' do
    let!(:account) { create_subject }
    let(:account_id) { account.id }

    it 'returns the original email, scrubs it, and closes the account' do
      original = account.email
      expect(described_class.erase!(account)).to eq(original)
      row = Account.with_pk(account_id)
      expect(row.email).to match(/\Aerased-#{account_id}@/)
      expect(row.status_id).to eq(3)
      expect(row.deleted_at).not_to be_nil
    end

    it 'deletes the profile + push subscriptions but retains roles/privileges + the skeleton' do
      described_class.erase!(account)
      expect(AccountProfile.where(account_id: account_id).count).to eq(0)
      expect(PushSubscription.where(account_id: account_id).count).to eq(0)
      expect(Account.where(id: account_id).count).to eq(1)
      expect(AccountRole.where(account_id: account_id).count).to eq(1)
      expect(AccountPrivilege.where(account_id: account_id).count).to eq(1)
    end

    it 'redacts the account audit PII and records system.data.erase' do
      described_class.erase!(account)
      login = AuditLog.where(actor_id: account_id, action_id: AuditAction.id_for!('user.login')).first
      expect(login[:actor_label]).to eq('[redacted]')
      erased = AuditLog.where(action_id: AuditAction.id_for!('system.data.erase'))
                       .where(Sequel.lit("payload->>'account_id' = ?", account_id.to_s))
      expect(erased.count).to eq(1)
    end
  end

  describe '.purge_retained!' do
    it 'hard-deletes an erased account once its audit rows have aged out' do
      account = create_subject
      id = account.id
      described_class.erase!(account)
      # Retention window passed, audit rows gone and the erasure predates every surviving row
      AuditLog.where(actor_id: id).delete
      AuditLog.where(Sequel.lit("payload->>'account_id' = ?", id.to_s)).delete
      Account.where(id: id).update(deleted_at: Time.utc(2000, 1, 1))

      expect { described_class.purge_retained! }.to change { Account.where(id: id).count }.from(1).to(0)
      expect(AccountRole.where(account_id: id).count).to eq(0)
    end

    it 'purges an erased account outright when the audit log is empty (no surviving rows to wait for)' do
      account = create_subject
      id = account.id
      described_class.erase!(account)
      AuditLog.dataset.delete

      expect { described_class.purge_retained! }.to change { Account.where(id: id).count }.from(1).to(0)
    end

    it 'leaves an erased account whose audit rows are still present' do
      account = create_subject
      described_class.erase!(account)
      expect { described_class.purge_retained! }.not_to(change { Account.where(id: account.id).count })
    end
  end
end
