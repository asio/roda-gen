# frozen_string_literal: true

require 'logger'

class FilteredLogger
  MASK = '<FILTERED>'

  LEVELS = %i[debug info warn error fatal unknown].freeze

  def initialize(logger, sensitive_keys)
    @logger    = logger
    @sensitive = sensitive_keys.to_h { |key| [key.to_s, true] }.freeze
    keys       = Regexp.union(sensitive_keys.map(&:to_s))
    # Query-string shaped values inside logged text, the Rodauth verify
    # and reset links carry their token as ?key=...
    @text_pattern = /([?&]#{keys}=)[^&\s"]+/
  end

  LEVELS.each do |level|
    define_method(level) do |message = nil, &block|
      if block
        @logger.public_send(level) { filter(block.call) }
      else
        @logger.public_send(level, filter(message))
      end
    end
  end

  def filter(value)
    case value
    when Hash
      value.to_h do |key, val|
        masked = @sensitive[key.to_s] ? MASK : filter(val)
        [key, masked]
      end
    when Array
      value.map { filter(it) }
    when String
      value.gsub(@text_pattern) { "#{Regexp.last_match(1)}#{MASK}" }
    else
      value
    end
  end

  def method_missing(name, ...)
    @logger.public_send(name, ...)
  end

  # include_private is Ruby's respond_to_missing? contract
  # :reek:BooleanParameter
  def respond_to_missing?(name, include_private = false)
    @logger.respond_to?(name, include_private) || super
  end
end
