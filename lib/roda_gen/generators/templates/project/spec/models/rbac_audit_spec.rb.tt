# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RbacAudit do
  let(:account) { Account.create(email: Faker::Internet.email(name: "rbacaudit-#{SecureRandom.hex(4)}")) }
  let(:role_name) { "role-#{SecureRandom.hex(4)}" }

  # authorization_spec asserts the seeded role list exactly and nothing rolls back, so roles made here go
  # Dataset deletes, so the teardown is not itself audited and does not trip the role_privileges FK
  after do
    RolePrivilege.where(role_id: role_name).delete
    Role.where(role: role_name).delete
  end

  # Audit log is shared across the whole run, so filter to rows this example wrote
  def rows_for(code)
    AuditLog.where(action_id: AuditAction.id_for!(code)).order(:occurred_at).all
  end

  def payloads_for(code, key, value)
    rows_for(code).map { it[:payload] }.select { it[key] == value }
  end

  describe 'grants against an account' do
    it 'logs rbac.account_role.grant with the pair' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      expect(payloads_for('rbac.account_role.grant', 'account_id', account.id))
        .to contain_exactly(hash_including('role_id' => 'admin'))
    end

    it 'logs rbac.account_role.revoke on destroy' do
      AccountRole.create(account_id: account.id, role_id: 'admin').destroy
      expect(payloads_for('rbac.account_role.revoke', 'account_id', account.id))
        .to contain_exactly(hash_including('role_id' => 'admin'))
    end

    it 'logs rbac.account_privilege.grant for a direct grant' do
      AccountPrivilege.create(account_id: account.id, privilege_id: 'accounts.read')
      expect(payloads_for('rbac.account_privilege.grant', 'account_id', account.id))
        .to contain_exactly(hash_including('privilege_id' => 'accounts.read'))
    end
  end

  describe 'changes to the role and privilege definitions' do
    it 'logs rbac.role.create' do
      Role.create(role: role_name, description: 'first')
      expect(payloads_for('rbac.role.create', 'role', role_name))
        .to contain_exactly(hash_including('description' => 'first'))
    end

    it 'logs rbac.role.update with the before/after diff' do
      Role.create(role: role_name, description: 'first').update(description: 'second')
      expect(payloads_for('rbac.role.update', 'role', role_name).first['changed'])
        .to eq('description' => %w[first second])
    end

    it 'logs rbac.role.delete' do
      Role.create(role: role_name, description: 'first').destroy
      expect(payloads_for('rbac.role.delete', 'role', role_name)).not_to be_empty
    end

    it 'logs rbac.role_privilege.grant when a role gains a privilege' do
      Role.create(role: role_name)
      RolePrivilege.create(role_id: role_name, privilege_id: 'flags.read')
      expect(payloads_for('rbac.role_privilege.grant', 'role_id', role_name))
        .to contain_exactly(hash_including('privilege_id' => 'flags.read'))
    end
  end

  describe 'actor attribution' do
    it 'falls back to a system actor outside a request' do
      AccountRole.create(account_id: account.id, role_id: 'admin')
      row = rows_for('rbac.account_role.grant').find { it[:payload]['account_id'] == account.id }
      expect(row[:actor_type_id]).to eq(AuditActorType.id_for!(:system))
    end

    it 'attributes the change to the actor AuditContext.as names' do
      AuditContext.as(actor_type: :user, actor_id: account.id, actor_label: 'granter@example.com') do
        AccountPrivilege.create(account_id: account.id, privilege_id: 'flags.read')
      end
      row = rows_for('rbac.account_privilege.grant').find { it[:payload]['account_id'] == account.id }
      expect(row[:actor_label]).to eq('granter@example.com')
    end

    it 'restores the previous resolver after the block' do
      AuditContext.as(actor_type: :user, actor_id: account.id) { nil }
      expect(AuditContext.current).to eq(AuditContext::SYSTEM)
    end
  end

  it 'skips an event missing from the verb map' do
    Role.create(role: role_name, description: 'first')
    partial = Class.new(Sequel::Model(:roles)) do
      include RbacAudit

      audit_rbac 'rbac.role', created: 'create'
    end
    partial.first(role: role_name).update(description: 'second')
    expect(payloads_for('rbac.role.update', 'role', role_name)).to be_empty
  end

  # Documents a real hole, Gdpr.delete_skeleton! clears grants this way on purpose and logs
  # system.data.erase for the erasure as a whole
  it 'does not log dataset-level deletes, which bypass Sequel hooks' do
    AccountRole.create(account_id: account.id, role_id: 'admin')
    AccountRole.where(account_id: account.id).delete
    expect(payloads_for('rbac.account_role.revoke', 'account_id', account.id)).to be_empty
  end
end
