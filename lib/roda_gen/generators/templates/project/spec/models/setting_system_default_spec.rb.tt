# frozen_string_literal: true

require 'spec_helper'

RSpec.describe SettingSystemDefault do
  let(:unique_name) { "zz.#{SecureRandom.hex(4)}" }

  it 'persists and looks up by name' do
    described_class.create(name: unique_name, value: Sequel.pg_jsonb_wrap('light'))
    expect(described_class[unique_name].value).to eq('light')
  end

  it 'populates created_at and updated_at from column defaults on INSERT' do
    row = described_class.create(name: unique_name, value: Sequel.pg_jsonb_wrap('en'))
    expect(row.created_at).not_to be_nil
    expect(row.updated_at).not_to be_nil
  end

  it 'bumps updated_at on UPDATE via the :timestamps plugin' do
    row = described_class.create(name: unique_name, value: Sequel.pg_jsonb_wrap('blue'))
    before = row.updated_at
    sleep 0.01
    row.update(value: Sequel.pg_jsonb_wrap('red'))
    expect(row.reload.updated_at).to be > before
  end
end
