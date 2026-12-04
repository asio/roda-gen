# frozen_string_literal: true

module AuthorizationHelper
  module InstanceMethods
    def require_privilege!(*privileges) # rubocop:disable Metrics/AbcSize -- log_audit call carries many kwargs
      # Fail closed on an empty list, [] - granted == [] would authorise everyone
      raise ArgumentError, 'require_privilege! requires at least one privilege code' if privileges.empty?

      granted = current_account&.all_privileges || []
      missing = privileges - granted
      return if missing.empty?

      log_audit(action:     'authorization.denied',
                actor_type: :user,
                actor_id:   current_account&.id,
                status:     :denied,
                metadata:   { method: request.request_method,
                              path:   request.path },
                payload:    { privileges:, granted: },
                error:      "missing: #{missing.join(', ')}")
      response.status = 403
      request.halt(response.finish)
    end
  end
end
