# frozen_string_literal: true

require_relative '../lib/rbac_audit'

class RolePrivilege < Sequel::Model
  include RbacAudit

  audit_rbac 'rbac.role_privilege', created: 'grant', deleted: 'revoke'

  unrestrict_primary_key

  many_to_one :role
  many_to_one :privilege
end
