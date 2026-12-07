# frozen_string_literal: true

module AuditHelper
  module InstanceMethods
    # Under impersonation current_account is the target, so the target is the
    # actor and the admin lands in metadata.impersonator_id, same split as log_audit
    # actor_type stays :user, not :admin, the rbac.* action code already says
    # it was an access-management change
    def audit_context
      account = current_account
      context = {
        actor_type:  account ? :user : :system,
        actor_id:    account&.id,
        actor_label: account&.email,
        request_id:  request.env['HTTP_X_REQUEST_ID'],
        session_id:  audit_session_id,
        ip_address:  request.ip
      }
      context[:metadata] = { impersonator_id: impersonator_account_id } if impersonating?
      context
    end

    # error: takes a String, Hash or Exception and lands under payload.error,
    # an Exception is serialised with class, message, backtrace and cause chain
    def log_audit(**kwargs)
      kwargs[:request_id] ||= request.env['HTTP_X_REQUEST_ID']
      kwargs[:session_id] ||= audit_session_id
      kwargs[:ip_address] ||= request.ip

      if kwargs[:actor_label].blank? && kwargs[:actor_type] == :user && current_account
        kwargs[:actor_label] = current_account.email
      end

      kwargs[:metadata] = (kwargs[:metadata] || {}).merge(impersonator_id: impersonator_account_id) if impersonating?

      if (e = kwargs.delete(:error))
        kwargs[:payload] = (kwargs[:payload] || {}).merge(error: serialize_audit_error(e))
      end

      AuditLog.record(**kwargs)
    end

    private

    # session['session_id'] is the public id, the literal cookie value, and an
    # append-only log must never store a replayable credential. The throwaway read
    # also loads the session, a first request has no id until the store generates one
    def audit_session_id
      session['session_id']
      session.id&.private_id
    end

    def serialize_audit_error(value, depth: 3)
      case value
      when Exception
        out = { class: value.class.name, message: value.message }
        out[:backtrace] = value.backtrace if value.backtrace
        out[:cause] = serialize_audit_error(value.cause, depth: depth - 1) if depth.positive? && value.cause
        out
      when Hash
        value
      else
        { message: value.to_s }
      end
    end
  end
end
