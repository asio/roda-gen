# frozen_string_literal: true

require 'spec_helper'

# Relies on the seeded admin role holding accounts.{read,update,delete,impersonate}
RSpec.describe Account do
  let(:account) { described_class.create(email: Faker::Internet.email(name: "spec-#{SecureRandom.hex(4)}")) }
  # country / language / time_zone stay literal since they FK into seeded reference rows
  let(:profile_attrs) do
    {
      account_id:               account.id,
      first_name:               Faker::Name.first_name,
      last_name:                Faker::Name.last_name,
      address:                  Faker::Address.street_address,
      postal_code:              Faker::Address.zip_code,
      city:                     Faker::Address.city,
      country:                  'SE',
      language:                 'sv',
      time_zone:                'Europe/Stockholm',
      mobile_number:            Faker::PhoneNumber.cell_phone,
      personal_identity_number: Faker::IDNumber.swedish_personal_identity_number
    }
  end

  describe '#profile' do
    it 'is nil until a profile row is created' do
      expect(account.profile).to be_nil
    end

    it 'returns the AccountProfile once created (1:1 association)' do
      AccountProfile.create(profile_attrs)
      expect(account.reload.profile).to be_a(AccountProfile)
      expect(account.profile.first_name).to eq(profile_attrs[:first_name])
    end
  end

  describe '#privilege?' do
    it 'is true on a direct grant in account_privileges' do
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect(account.privilege?('accounts.read')).to be true
    end

    it 'is true via a role grant (admin → accounts.read by seed)' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      expect(account.privilege?('accounts.read')).to be true
    end

    it 'is false when neither direct nor role-granted (user has no seeded privileges)' do
      AccountRole.create(account_id: account.id, role_id: 'user')
      expect(account.privilege?('accounts.read')).to be false
    end

    context 'with multiple privileges (all-of semantics)' do
      it 'is true when every listed privilege is held' do
        AccountRole.create(account_id: account.id, role_id: 'admin')
        expect(account.privilege?('accounts.read', 'accounts.update')).to be true
      end

      it 'is false when at least one is missing' do
        AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
        expect(account.privilege?('accounts.read', 'accounts.update')).to be false
      end
    end

    # Fails closed, [] - all_privileges == [] would otherwise be true. Symmetric with require_privilege!
    it 'raises ArgumentError when called with no privileges' do
      expect { account.privilege? }.to raise_error(ArgumentError, /at least one/)
    end
  end

  describe '#all_privileges' do
    it 'is empty when no roles or grants exist' do
      expect(account.all_privileges).to eq([])
    end

    it 'returns only the direct grants when no role is held' do
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect(account.all_privileges).to contain_exactly('accounts.read')
    end

    it 'unions direct + role grants and deduplicates overlapping entries' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      # admin already grants accounts.read by seed, the direct grant duplicates it
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect(account.all_privileges).to contain_exactly(
        'accounts.read', 'accounts.update', 'accounts.delete', 'accounts.impersonate', 'accounts.unlock',
        'flags.read', 'flags.manage'
      )
    end

    it 'queries once per instance however many times it is asked' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      allow(account).to receive(:direct_privileges_dataset).and_call_original
      3.times { account.all_privileges }
      expect(account).to have_received(:direct_privileges_dataset).once
    end

    it 'drops the memo on reload, so a later grant is picked up' do
      expect(account.all_privileges).to eq([])
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect(account.reload.all_privileges).to contain_exactly('accounts.read')
    end
  end
end
