# frozen_string_literal: true

require_relative '../lib/audit_lookup'

class AuditStatus < Sequel::Model(Sequel[:audit_log][:statuses])
  extend AuditLookup

  unrestrict_primary_key
end
