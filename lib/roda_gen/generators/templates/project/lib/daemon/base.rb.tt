# frozen_string_literal: true

require 'logger'

module Daemons
  # Shared scaffolding for long-running daemons under +lib/daemon/+.
  # Handles signal trapping, stop-flag bookkeeping, the logger, and two
  # ready-made run loops. systemd owns start/stop/restart and journald
  # capture, this base class owns what happens inside the process.
  #
  # == Usage
  #
  # Subclass +Daemons::Base+ and implement +#run+. Use one of the loop
  # helpers below or write your own.
  #
  # === Polling
  #
  #   class Heartbeat < Daemons::Base
  #     def run  = run_polling(interval: 5)
  #     def tick = @logger.info("[#{tag}] alive")
  #   end
  #
  # === LISTEN/NOTIFY
  #
  #   class PushSender < Daemons::Base
  #     CHANNELS = %w[send_push].freeze
  #
  #     def initialize(db: DB, **opts)
  #       super(**opts)
  #       @db = db
  #     end
  #
  #     def run = run_listening(@db, CHANNELS)
  #     def handle_send_push(payload); end
  #   end
  class Base
    # Stores the logger and clears the stop flag. Concrete daemons that
    # override +#initialize+ should call +super+.
    def initialize(logger: Logger.new($stdout))
      @logger = logger
      @stop   = false
    end

    # Polling loop. Calls +#tick+ every +interval+ seconds until INT or
    # TERM sets the stop flag. Override +#tick+ to do the work.
    def run_polling(interval: 5)
      trap_signals!
      @logger.info("[#{tag}] starting")
      until @stop
        tick
        sleep interval
      end
      @logger.info("[#{tag}] stopping")
    end

    # LISTEN/NOTIFY loop, wrapping +db.listen_job+ from
    # sequel-listen_job. Each notification dispatches to
    # +handle_<channel>(payload)+, each +timeout+-second window without
    # a notification invokes +#tick+, so periodic chores and event
    # handling can share one daemon.
    def run_listening(db, channels, timeout: 5)
      trap_signals!
      @logger.info("[#{tag}] listening on #{channels.join(', ')}")

      db.listen_job(channels, timeout: timeout, loop: true) do |channel, _pid, payload|
        break if @stop

        if channel
          handle(channel, payload)
        else
          tick
        end
      end

      @logger.info("[#{tag}] stopping")
    end

    # Periodic-work hook. Called on +run_listening+ timeouts and as the
    # body of +run_polling+. Default is a no-op.
    def tick; end

    # Dispatches a channel notification to +handle_<channel>(payload)+.
    # Unknown channels are silently ignored. Public so specs can drive
    # dispatch without a live LISTEN/NOTIFY loop.
    def handle(channel, payload)
      method = :"handle_#{channel}"
      send(method, payload) if respond_to?(method, true)
    end

    private

    def trap_signals!
      trap('INT')  { @stop = true }
      trap('TERM') { @stop = true }
    end

    # +Daemons::PushSender+ → +"push_sender"+, for log tags
    def tag
      @tag ||= self.class.name.split('::').last
                   .gsub(/(?<=.)([A-Z])/, '_\1')
                   .downcase
    end
  end
end
