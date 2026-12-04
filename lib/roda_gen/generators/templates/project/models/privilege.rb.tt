# frozen_string_literal: true

require_relative '../lib/rbac_audit'

class Privilege < Sequel::Model
  include RbacAudit

  audit_rbac 'rbac.privilege', created: 'create', updated: 'update', deleted: 'delete'

  set_primary_key :privilege
  unrestrict_primary_key

  many_to_many :roles,
               left_key:   :privilege_id,
               right_key:  :role_id,
               join_table: :role_privileges
  many_to_many :accounts,
               left_key:   :privilege_id,
               right_key:  :account_id,
               join_table: :account_privileges
end
