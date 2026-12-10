# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Settings do
  describe 'tier resolution' do
    let!(:account_id) { Account.create(email: Faker::Internet.email(name: "lookup-#{SecureRandom.hex(4)}")).id }
    let(:name)        { "zz.#{SecureRandom.hex(4)}" }

    before { SettingSystemDefault.create(name: name, value: Sequel.pg_jsonb_wrap('light')) }

    describe '.for_system' do
      it 'returns the system default' do
        expect(described_class.for_system(name)).to eq('light')
      end

      it 'returns nil for an unregistered name (LANGUAGE sql function, no raise)' do
        expect(described_class.for_system("zz.never.#{SecureRandom.hex(4)}")).to be_nil
      end
    end

    describe '.for_user' do
      it 'falls back to the system default when no user value is set' do
        expect(described_class.for_user(name, account_id)).to eq('light')
      end

      it 'returns the user override when set' do
        SettingUserValue.create(name: name, account_id: account_id, value: Sequel.pg_jsonb_wrap('mint'))
        expect(described_class.for_user(name, account_id)).to eq('mint')
      end
    end
  end

  describe '.for_system against seeded values' do
    it 'returns the seeded JSONB integer for a known name (scalar passes through)' do
      expect(described_class.for_system('password_minimum_length')).to eq(12)
    end
  end

  describe 'interval auto-coercion' do
    # session_inactivity_timeout seeds as "4 hours"
    it 'returns an ActiveSupport::Duration for duration-shaped JSONB strings' do
      expect(described_class.for_system('session_inactivity_timeout')).to eq(4.hours)
    end

    it 'auto-coerces under for_user too (falls back through to the system tier)' do
      account_id = Account.create(email: Faker::Internet.email(name: "secspec-#{SecureRandom.hex(4)}")).id
      expect(described_class.for_user('session_inactivity_timeout', account_id)).to eq(4.hours)
    end

    it "leaves non-interval strings unchanged (try_interval returns NULL for 'light')" do
      name = "zz.#{SecureRandom.hex(4)}"
      SettingSystemDefault.create(name: name, value: Sequel.pg_jsonb_wrap('light'))
      expect(described_class.for_system(name)).to eq('light')
    end

    it 'parses composite interval strings (PG accepts "1 day 6 hours")' do
      name = "zz.#{SecureRandom.hex(4)}"
      SettingSystemDefault.create(name: name, value: Sequel.pg_jsonb_wrap('1 day 6 hours'))
      expect(described_class.for_system(name)).to eq(1.day + 6.hours)
    end
  end

  # The session-expiration knobs read for_system on every logged-in request
  describe 'system-value memo' do
    let(:name) { "zz.cache.#{SecureRandom.hex(4)}" }

    before { SettingSystemDefault.create(name: name, value: Sequel.pg_jsonb_wrap('one')) }

    it 'hits the database once per TTL window' do
      allow(described_class).to receive(:fetch_system).and_call_original
      2.times { described_class.for_system(name) }
      expect(described_class).to have_received(:fetch_system).once
    end

    it 'busts the entry when SettingSystemDefault saves' do
      expect(described_class.for_system(name)).to eq('one')
      SettingSystemDefault.with_pk!(name).update(value: Sequel.pg_jsonb_wrap('two'))
      expect(described_class.for_system(name)).to eq('two')
    end

    it 'expires entries after CACHE_TTL' do
      described_class.for_system(name)
      DB[:setting_system_defaults].where(name: name).update(value: Sequel.pg_jsonb_wrap('later'))

      now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      allow(Process).to receive(:clock_gettime).and_return(now + Settings::CACHE_TTL + 1)
      expect(described_class.for_system(name)).to eq('later')
    end
  end
end
