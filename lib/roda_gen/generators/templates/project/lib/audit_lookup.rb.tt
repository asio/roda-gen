# frozen_string_literal: true

# Extend on a Sequel::Model with a code column, the id is the row's primary key
module AuditLookup
  def id_for!(code)
    cache[code.to_s] || raise(ArgumentError, unknown_code_message(code))
  end

  def cache
    @cache ||= all.to_h { |row| [row.code, row.pk] }
  end

  def refresh_cache!
    @cache = nil
  end

  def unknown_code_message(code)
    label = name.gsub(/([a-z])([A-Z])/, '\1 \2').downcase
    "Unknown #{label}: #{code.inspect}. Known: #{cache.keys.inspect}"
  end
end
