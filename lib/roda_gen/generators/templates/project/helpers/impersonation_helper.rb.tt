# frozen_string_literal: true

# Start lives in routes/admin.rb, this module owns the checks and the switch back
module ImpersonationHelper
  module InstanceMethods
    # nested: become_account overwrites its previous_account_id stash on every switch,
    # a second impersonation would lose the original admin
    # two_factor: Rodauth would hold the switched session at the target's own 2FA prompt
    # privileges: impersonation must never grant more than the admin already holds
    def impersonation_refusal(target)
      return 'nested' if impersonating?
      return 'self' if target.id == current_account.id
      return 'not_open' unless target.status_id == 2
      return 'two_factor' if second_factor_setup?(target)
      return 'privileges' unless (target.all_privileges - current_account.all_privileges).empty?

      nil
    end

    # Mirrors two_factor_authentication_setup?, which Rodauth only answers for the
    # account already loaded into the request
    def second_factor_setup?(account)
      !DB[:account_otp_keys].where(id: account.id).empty? ||
        !DB[:account_recovery_codes].where(id: account.id).empty? ||
        !DB[:account_webauthn_keys].where(account_id: account.id).empty?
    end

    def refuse_impersonation!(request, target, reason)
      return unless reason

      log_audit(action: 'admin.impersonate.start', actor_type: :admin,
                actor_id: current_account.id, actor_label: current_account.email,
                status: :denied, payload: { target_account_id: target.id, reason: reason })
      response.status = 403
      request.halt(response.finish)
    end

    def start_impersonation!(target)
      rodauth.become_account(target)
      rotate_session_id!
      request.env.delete('app.current_account')
    end

    def stop_impersonation!(reason: nil)
      target = current_account
      admin  = Account.with_pk(impersonator_account_id)
      restore_impersonator!(admin)

      payload = { target_account_id: target.id }
      payload[:reason] = reason if reason
      log_audit(action: 'admin.impersonate.stop', actor_type: :admin,
                actor_id: admin&.id, actor_label: admin&.email, status: :success, payload: payload)
    end

    # A revoked grant must not keep an already-switched session acting as the target
    def enforce_impersonation_grant!
      return if Account.with_pk(impersonator_account_id)&.privilege?('accounts.impersonate')

      stop_impersonation!(reason: 'grant_revoked')
    end

    # An identity switch rotates the SID like login does, a fixated id must not
    # survive an elevation boundary
    def rotate_session_id!
      request.env['rack.session.options'][:renew] = true
    end

    private

    # The stash goes before the switch back, clear_session would otherwise restore it,
    # and again after, become_account rewrites it during the switch
    def restore_impersonator!(admin)
      drop_impersonation_stash
      admin&.status_id == 2 ? rodauth.become_account(admin) : rodauth.clear_session
      drop_impersonation_stash
      rotate_session_id!
      request.env.delete('app.current_account')
    end

    def drop_impersonation_stash
      session.delete('previous_account_id')
      session.delete(:previous_account_id)
    end
  end
end
