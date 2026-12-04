# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'web role boundary' do
  it 'web specs talk to the DB as the foo_web role' do
    role = DB[Sequel.lit('SELECT current_user')].get(:current_user)
    expect(role).to end_with('_web')
  end

  it 'web role has no SELECT on audit_log.audit_log' do
    expect { DB[Sequel[:audit_log][:audit_log]].count }
      .to raise_error(Sequel::DatabaseError, /permission denied/i)
  end

  it 'ADMIN_DB is connected as the app role and can SELECT audit_log.audit_log' do
    role = ADMIN_DB[Sequel.lit('SELECT current_user')].get(:current_user)
    expect(role).to end_with('_app')
    expect { ADMIN_DB[Sequel[:audit_log][:audit_log]].count }.not_to raise_error
  end
end
