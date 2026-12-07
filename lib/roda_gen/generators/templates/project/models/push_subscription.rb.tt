# frozen_string_literal: true

require 'ipaddr'
require 'uri'

class PushSubscription < Sequel::Model
  many_to_one :account

  # Re-subscribing refreshes the keys and re-points the row at the current account
  def self.upsert(**attrs)
    dataset.insert_conflict(target: :endpoint, update: attrs.except(:endpoint)).insert(attrs)
  end

  # A browser push endpoint is always https on the default port at a public vendor
  # hostname. Anything else turns the sender daemon into an SSRF proxy: Caddy's
  # admin API on localhost:2019, cloud metadata on an IP literal, internal services
  def self.safe_endpoint?(url)
    uri = URI.parse(url.to_s)
    return false unless uri.is_a?(URI::HTTPS) && uri.port == 443

    host = uri.hostname.to_s
    return false if host.empty? || host == 'localhost' || host.end_with?('.local', '.internal')

    !ip_literal?(host)
  rescue URI::InvalidURIError
    false
  end

  def self.ip_literal?(host)
    IPAddr.new(host)
    true
  rescue IPAddr::InvalidAddressError
    false
  end
end
