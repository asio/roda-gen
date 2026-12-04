# frozen_string_literal: true

require 'spec_helper'
require_relative '../../lib/daemon/base'

RSpec.describe Daemons::Base do
  let(:logger) { instance_double(Logger, info: nil) }

  # stub_const names the anonymous class, #tag reads self.class.name
  let(:daemon_class) do
    stub_const('Daemons::TestDaemon', Class.new(Daemons::Base) do
      def initialize(**opts)
        super
        @ticks = 0
      end

      attr_reader :ticks

      def tick
        @ticks += 1
      end

      def handle_demo(payload)
        @last_payload = payload
      end

      attr_reader :last_payload
    end)
  end

  describe '#run_polling' do
    it 'calls tick on each iteration until @stop is set, bookending with start/stop log lines' do
      daemon = daemon_class.new(logger: logger)
      # Don't clobber INT/TERM in the test process, stop the loop from inside the first tick
      allow(daemon).to receive(:trap_signals!)
      allow(daemon).to receive(:sleep) # don't actually wait 5s in tests
      allow(daemon).to receive(:tick).and_wrap_original do |original|
        original.call
        daemon.instance_variable_set(:@stop, true)
      end

      daemon.run_polling(interval: 0.01)

      expect(daemon).to have_received(:tick).once
      expect(logger).to have_received(:info).with(/starting/)
      expect(logger).to have_received(:info).with(/stopping/)
    end
  end

  describe '#run_listening' do
    # listen_job yields (channel, pid, payload) per notification and (nil, nil, nil) on timeout. The
    # sequel-listen_job extension adds it at runtime, so the verified-double cop can't see it on Sequel::Database
    let(:db_double) { double('DB') } # rubocop:disable RSpec/VerifiedDoubles

    it 'dispatches a notification through #handle and ticks on the (nil, _, _) timeout event' do
      daemon = daemon_class.new(logger: logger)
      allow(daemon).to receive(:trap_signals!)
      allow(db_double).to receive(:listen_job) do |_channels, **_opts, &block|
        block.call(nil, 0, nil)          # timeout → tick
        block.call('demo', 0, 'hello')   # notification → handle('demo', 'hello')
      end

      daemon.run_listening(db_double, %w[demo])

      expect(daemon.ticks).to eq(1)
      expect(daemon.last_payload).to eq('hello')
      expect(logger).to have_received(:info).with(/listening on demo/)
      expect(logger).to have_received(:info).with(/stopping/)
    end

    it 'breaks out of the listen loop when @stop is set before a yield' do
      daemon = daemon_class.new(logger: logger)
      allow(daemon).to receive(:trap_signals!)
      daemon.instance_variable_set(:@stop, true)
      allow(db_double).to receive(:listen_job) do |_channels, **_opts, &block|
        block.call('demo', 0, 'ignored') # the break should fire first
      end

      daemon.run_listening(db_double, %w[demo])

      expect(daemon.last_payload).to be_nil
    end
  end

  describe '#handle' do
    it 'silently ignores a channel with no matching handler method' do
      daemon = daemon_class.new(logger: logger)
      expect { daemon.handle('no_such_channel', 'payload') }.not_to raise_error
    end
  end

  describe '#trap_signals!' do
    it 'installs INT + TERM handlers that flip @stop to true' do
      daemon = daemon_class.new(logger: logger)
      captured = {}
      # Kernel#trap is called via implicit self, so stubbing it on the daemon intercepts it
      allow(daemon).to receive(:trap) { |sig, &blk| captured[sig] = blk }

      daemon.send(:trap_signals!)

      expect(captured.keys).to contain_exactly('INT', 'TERM')
      captured['INT'].call
      expect(daemon.instance_variable_get(:@stop)).to be true
    end
  end
end
