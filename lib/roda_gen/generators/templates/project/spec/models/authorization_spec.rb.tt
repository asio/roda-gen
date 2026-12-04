# frozen_string_literal: true

require 'spec_helper'

RSpec.describe 'RBAC tables' do
  let(:account) { Account.create(email: Faker::Internet.email(name: "rbac-#{SecureRandom.hex(4)}")) }

  describe 'seeded data (db/migrate/create_authorization.rb)' do
    it 'has admin + user roles' do
      expect(Role.select_map(:role)).to contain_exactly('admin', 'user')
    end

    it 'has the accounts.* privileges' do
      expect(Privilege.select_map(:privilege)).to include(
        'accounts.read', 'accounts.update', 'accounts.delete', 'accounts.impersonate', 'accounts.unlock'
      )
    end

    it 'grants admin every seeded privilege' do
      admin = Role['admin']
      # privileges and role_privileges both carry a privilege column, bare :privilege raises PG::AmbiguousColumn
      expect(admin.privileges_dataset.select_map(Sequel[:privileges][:privilege]))
        .to contain_exactly(
          'accounts.read', 'accounts.update', 'accounts.delete', 'accounts.impersonate', 'accounts.unlock',
          'flags.read', 'flags.manage'
        )
    end
  end

  describe 'AccountRole' do
    it 'composite PK rejects duplicate (account_id, role) pairs' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      expect { AccountRole.create(account_id: account.id, role_id: 'admin') }
        .to raise_error(Sequel::UniqueConstraintViolation)
    end

    it 'allows the same role for different accounts' do
      AccountRole.create(account_id: account.id, role_id: 'user')
      other = Account.create(email: Faker::Internet.email(name: "rbac2-#{SecureRandom.hex(4)}"))
      expect { AccountRole.create(account_id: other.id, role_id: 'user') }.not_to raise_error
    end

    it 'rejects an unknown role via FK constraint' do
      expect { AccountRole.create(account_id: account.id, role_id: 'no-such-role') }
        .to raise_error(Sequel::ForeignKeyConstraintViolation)
    end
  end

  describe 'AccountPrivilege' do
    it 'composite PK rejects duplicate (account_id, privilege) pairs' do
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect { AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read') }
        .to raise_error(Sequel::UniqueConstraintViolation)
    end

    it 'rejects an unknown privilege via FK constraint' do
      expect { AccountPrivilege.create(account_id: account.id, privilege_id: 'made.up') }
        .to raise_error(Sequel::ForeignKeyConstraintViolation)
    end
  end

  describe 'RolePrivilege' do
    it 'rejects an unknown role or privilege via FK constraint' do
      expect { RolePrivilege.create(role_id: 'admin',       privilege_id: 'made.up') }
        .to raise_error(Sequel::ForeignKeyConstraintViolation)
      expect { RolePrivilege.create(role_id: 'no-such',     privilege_id: 'accounts.read') }
        .to raise_error(Sequel::ForeignKeyConstraintViolation)
    end
  end

  describe 'Role#accounts / Privilege#accounts' do
    it 'reaches accounts through account_roles' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      expect(Role['admin'].accounts_dataset.select_map(:id)).to include(account.id)
    end

    it 'reaches accounts through account_privileges (direct grants)' do
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect(Privilege['accounts.read'].accounts_dataset.select_map(:id)).to include(account.id)
    end
  end
end
