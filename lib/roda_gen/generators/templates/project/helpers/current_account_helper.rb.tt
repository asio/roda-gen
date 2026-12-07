# frozen_string_literal: true

module CurrentAccountHelper
  # Memoised in env so locale_kit's middleware and the route helper share one read
  # account_id is Rodauth's own session value, under impersonation become_account
  # has already switched it to the target
  def self.lookup(env)
    env['app.current_account'] ||= begin
      session = env['rack.session']
      id = session && (session['account_id'] || session[:account_id])
      # eager, not eager_graph, since eager_graph returns raw Hashes for this one_to_one.
      # A closed account never resolves, whatever session rows still point at it
      id && Account.eager(:profile).where(id: id).exclude(status_id: 3).first
    end
  end

  # previous_account_id is rodauth-become_account's stash of the pre-switch identity
  def self.impersonator_id(env)
    session = env['rack.session']
    session && (session['previous_account_id'] || session[:previous_account_id])
  end

  def self.impersonating?(env) = impersonator_id(env).present?

  module InstanceMethods
    def current_account = CurrentAccountHelper.lookup(request.env)

    def impersonator_account_id = CurrentAccountHelper.impersonator_id(request.env)

    def impersonating? = CurrentAccountHelper.impersonating?(request.env)
  end
end
