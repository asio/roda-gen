# frozen_string_literal: true

require_relative '../lib/rbac_audit'

class Role < Sequel::Model
  include RbacAudit

  audit_rbac 'rbac.role', created: 'create', updated: 'update', deleted: 'delete'

  set_primary_key :role
  unrestrict_primary_key

  many_to_many :accounts,
               left_key:   :role_id,
               right_key:  :account_id,
               join_table: :account_roles
  many_to_many :privileges,
               left_key:   :role_id,
               right_key:  :privilege_id,
               join_table: :role_privileges
end
