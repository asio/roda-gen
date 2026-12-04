# frozen_string_literal: true

require 'spec_helper'

# SecureRandom suffixes so rows committed by earlier runs don't collide on the composite PK (name, account_id)
RSpec.describe SettingUserValue do
  let!(:account_id) { Account.create(email: Faker::Internet.email(name: "uvspec-#{SecureRandom.hex(4)}")).id }
  let(:name)        { "zz.#{SecureRandom.hex(4)}" }

  before do
    SettingSystemDefault.create(name: name, value: Sequel.pg_jsonb_wrap('light'))
  end

  it 'persists a per-account override' do
    described_class.create(name: name, account_id: account_id, value: Sequel.pg_jsonb_wrap('dark'))
    expect(described_class[name: name, account_id: account_id].value).to eq('dark')
  end

  it 'enforces composite PK uniqueness' do
    described_class.create(name: name, account_id: account_id, value: Sequel.pg_jsonb_wrap('dark'))
    expect do
      described_class.create(name: name, account_id: account_id, value: Sequel.pg_jsonb_wrap('mint'))
    end.to raise_error(Sequel::UniqueConstraintViolation)
  end

  it 'bumps updated_at on UPDATE via the :timestamps plugin' do
    row = described_class.create(name: name, account_id: account_id, value: Sequel.pg_jsonb_wrap('dark'))
    before = row.updated_at
    sleep 0.01
    row.update(value: Sequel.pg_jsonb_wrap('mint'))
    expect(row.reload.updated_at).to be > before
  end
end
