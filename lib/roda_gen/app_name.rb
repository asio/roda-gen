# frozen_string_literal: true

module RodaGen
  # Value object for an application name. Validates against a strict regex
  # (lowercase snake_case with single underscores), rejects reserved words,
  # and exposes the snake/camel/human/dash casings needed by the templates.
  class AppName
    VALID = /\A[a-z][a-z0-9]*(_[a-z0-9]+)*\z/
    RESERVED = %w[ruby roda sequel rack rake spec test app config lib bin vendor tmp log].freeze

    class InvalidName < StandardError; end

    attr_reader :raw

    def initialize(raw)
      @raw = raw.to_s
      raise InvalidName, "invalid name #{@raw.inspect}: must match #{VALID.source}" unless VALID.match?(@raw)
      raise InvalidName, "#{@raw.inspect} is reserved" if RESERVED.include?(@raw)
    end

    def snake = @raw

    def camel = @raw.split('_').map(&:capitalize).join

    def human = @raw.split('_').map(&:capitalize).join(' ')

    def dash = @raw.tr('_', '-')
  end
end
