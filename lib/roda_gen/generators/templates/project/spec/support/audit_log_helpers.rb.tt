# frozen_string_literal: true

module AuditLogHelpers
  # Reads through ADMIN_DB since the web role has INSERT-only on audit_log.audit_log. Returns the raw
  # row Hash (row[:actor_id], not row.actor_id). Pass at least one scope, parallel workers share the test DB
  def last_audit(action, status: nil, actor_id: nil, request_id: nil, actor_label: nil)
    scope = ADMIN_DB[Sequel[:audit_log][:audit_log]]
            .where(action_id: AuditAction.id_for!(action))
    scope = scope.where(status_id:   AuditStatus.id_for!(status)) if status
    scope = scope.where(actor_id:    actor_id)    if actor_id
    scope = scope.where(request_id:  request_id)  if request_id
    scope = scope.where(actor_label: actor_label) if actor_label
    scope.order(Sequel.desc(:occurred_at)).first
  end

  def last_request_id
    last_response.headers['X-Request-Id']
  end
end

RSpec.configure { |c| c.include AuditLogHelpers, type: :web }
