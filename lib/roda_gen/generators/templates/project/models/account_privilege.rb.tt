# frozen_string_literal: true

require_relative '../lib/rbac_audit'

# Direct grant, the escape hatch when one account needs a privilege without a role
class AccountPrivilege < Sequel::Model
  include RbacAudit

  audit_rbac 'rbac.account_privilege', created: 'grant', deleted: 'revoke'

  unrestrict_primary_key

  many_to_one :account
  many_to_one :privilege
end
