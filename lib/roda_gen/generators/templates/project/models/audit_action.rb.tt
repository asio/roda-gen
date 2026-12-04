# frozen_string_literal: true

require_relative '../lib/audit_lookup'

# Audit action codes, for instance 'user.login'
class AuditAction < Sequel::Model(Sequel[:audit_log][:actions])
  extend AuditLookup

  unrestrict_primary_key

  def self.unknown_code_message(code) # :nodoc:
    <<~MSG.chomp
      Unknown audit action: #{code.inspect}. Register it first, e.g.:

        AuditAction.create(
          code:        '#{code}',
          category:    'auth',
          description: '...'
        )
        AuditAction.refresh_cache!
    MSG
  end
end
