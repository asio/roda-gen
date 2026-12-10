# frozen_string_literal: true

# A JSONB string shaped like "14 days" comes back as ActiveSupport::Duration.
# System values are memoized for CACHE_TTL seconds, the session-expiration
# knobs read them on every logged-in request; SettingSystemDefault busts the
# entry on save, so an in-process admin change still applies immediately
module Settings
  CACHE_TTL = 30

  @cache = {} # rubocop:disable ThreadSafety/MutableClassInstanceVariable -- mutated under @mutex, freezing would break it
  @mutex = Mutex.new

  def self.for_system(name)
    key = name.to_s
    now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    @mutex.synchronize do
      value, expires_at = @cache[key]
      return value if expires_at && expires_at > now
    end

    value = fetch_system(key)
    @mutex.synchronize { @cache[key] = [value, now + CACHE_TTL] }
    value
  end

  def self.invalidate!(name = nil)
    @mutex.synchronize { name ? @cache.delete(name.to_s) : @cache.clear }
  end

  def self.fetch_system(name)
    row = DB.fetch(<<~SQL, name).first
      SELECT v, CASE WHEN jsonb_typeof(v) = 'string'
                     THEN try_interval(v #>> '{}') END AS coerced
      FROM (SELECT get_system_setting(?) AS v) _
    SQL
    row[:coerced] || row[:v]
  end

  # Uncached: user-tier reads are per-account and only run on the routes
  # that need them
  def self.for_user(name, account_id)
    row = DB.fetch(<<~SQL, name.to_s, account_id).first
      SELECT v, CASE WHEN jsonb_typeof(v) = 'string'
                     THEN try_interval(v #>> '{}') END AS coerced
      FROM (SELECT get_user_setting(?, ?) AS v) _
    SQL
    row[:coerced] || row[:v]
  end
end
