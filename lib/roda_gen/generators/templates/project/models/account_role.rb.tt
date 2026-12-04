# frozen_string_literal: true

require_relative '../lib/rbac_audit'

class AccountRole < Sequel::Model
  include RbacAudit

  audit_rbac 'rbac.account_role', created: 'grant', deleted: 'revoke'

  unrestrict_primary_key

  many_to_one :account
  many_to_one :role
end
