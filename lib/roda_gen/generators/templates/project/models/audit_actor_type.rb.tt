# frozen_string_literal: true

require_relative '../lib/audit_lookup'

# Impersonation is metadata.impersonator_id, not an actor type
class AuditActorType < Sequel::Model(Sequel[:audit_log][:actor_types])
  extend AuditLookup

  unrestrict_primary_key
end
