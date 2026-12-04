# frozen_string_literal: true

module FeatureFlagHelper
  FLAG_OPS = {
    'enable'     => ->(feature, _value) { feature.enable },
    'disable'    => ->(feature, _value) { feature.disable },
    'percentage' => ->(feature, value)  { feature.enable_percentage_of_actors(value.to_i.clamp(0, 100)) }
  }.freeze

  module InstanceMethods
    def flag?(key)
      current_account ? Flipper.enabled?(key, current_account) : Flipper.enabled?(key)
    end

    def apply_flag_op(feature, operation, value)
      FLAG_OPS[operation]&.call(feature, value)
    end

    def flag_state_label(feature)
      case feature.state
      when :on  then t('admin.flags.state.enabled')
      when :off then t('admin.flags.state.disabled')
      else t('admin.flags.state.partial', percentage: feature.percentage_of_actors_value)
      end
    end

    # Only reached after require_privilege! 'flags.manage', so current_account is never nil
    def audit_flag(key, operation)
      log_audit(action: 'admin.flag.update', actor_type: :admin, actor_id: current_account.id,
                actor_label: current_account.email, status: :success,
                payload: { flag: key, op: operation })
    end
  end
end
