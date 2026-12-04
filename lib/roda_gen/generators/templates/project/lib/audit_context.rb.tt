# frozen_string_literal: true

# Resolver is lazy (a callable, not a Hash) since resolving reads current_account
# and almost no request touches an audited table
module AuditContext
  SYSTEM = { actor_type: :system, actor_id: nil, actor_label: nil }.freeze

  class << self
    def resolver = Thread.current[:audit_context]

    def resolver=(callable)
      Thread.current[:audit_context] = callable
    end

    def current = resolver&.call || SYSTEM

    # Attribute every audited write in the block to one actor
    def as(**fields)
      previous = resolver
      self.resolver = -> { fields }
      yield
    ensure
      self.resolver = previous
    end
  end
end
