# frozen_string_literal: true

require_relative 'audit_context'

# An event left out of the verb map is not logged. Dataset-level writes
# (AccountRole.where(...).delete) skip Sequel's hooks and so skip this,
# Gdpr.delete_skeleton! relies on that and logs system.data.erase instead
module RbacAudit
  def self.included(model)
    model.plugin :dirty
    model.extend(ClassMethods)
  end

  module ClassMethods
    def audit_rbac(prefix, **verbs)
      @audit_rbac_actions = verbs.to_h { |event, verb| [event, "#{prefix}.#{verb}"] }.freeze
    end

    def audit_rbac_action(event) = @audit_rbac_actions[event]
  end

  def after_create
    super
    record_rbac_audit(:created, values)
  end

  def after_update
    super
    # column_changes, not previous_changes: the dirty plugin assigns previous_changes
    # after its own after_update calls super, so it is still nil here
    record_rbac_audit(:updated, values.merge(changed: column_changes))
  end

  def after_destroy
    super
    record_rbac_audit(:deleted, values)
  end

  private

  def record_rbac_audit(event, payload)
    action = model.audit_rbac_action(event)
    return unless action

    AuditLog.record(action: action, payload: payload, status: :success, **AuditContext.current)
  end
end
