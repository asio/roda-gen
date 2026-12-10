# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::Generators::Daemon do
  it 'creates lib/daemon/<name>.rb as a Daemons::Base LISTEN/NOTIFY daemon' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['heartbeat'], force: true).invoke_all
      end

      file = File.join(root, 'lib/daemon/heartbeat.rb')
      expect(File.exist?(file)).to be(true)
      contents = File.read(file)
      expect(contents).to include('class Heartbeat < Daemons::Base')
      expect(contents).to include('CHANNELS = %w[heartbeat].freeze')
      expect(contents).to include('run_listening(@db, CHANNELS)')
      expect(contents).to include('def handle_heartbeat(payload)')
    end
  end

  it 'creates bin/<name> and chmods it executable' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['heartbeat'], force: true).invoke_all
      end

      bin = File.join(root, 'bin/heartbeat')
      expect(File.exist?(bin)).to be true
      expect(File.executable?(bin)).to be true
      contents = File.read(bin)
      expect(contents).to include('Daemons::Heartbeat.new.run')
      expect(contents).to match(/ENV\['DATABASE_ROLE'\]\s*=\s*'app'/)
    end
  end

  it 'appends the daemon to Procfile.dev exactly once' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['heartbeat'], force: true).invoke_all
        described_class.new(['heartbeat'], force: true).invoke_all
      end

      procfile = File.read(File.join(root, 'Procfile.dev'))
      expect(procfile.scan(%r{^heartbeat: bundle exec bin/heartbeat$}).size).to eq(1)
    end
  end

  it 'creates spec/daemons/<name>_spec.rb exercising the handler' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['heartbeat'], force: true).invoke_all
      end

      file = File.join(root, 'spec/daemons/heartbeat_spec.rb')
      expect(File.exist?(file)).to be true
      contents = File.read(file)
      expect(contents).to include('RSpec.describe Daemons::Heartbeat')
      expect(contents).to include('#handle_heartbeat')
    end
  end

  it 'honors --channel to override the default PG channel' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['orders'], force: true, channel: 'order_placed').invoke_all
      end

      daemon = File.read(File.join(root, 'lib/daemon/orders.rb'))
      expect(daemon).to include('CHANNELS = %w[order_placed].freeze')
      expect(daemon).to include('def handle_order_placed(payload)')

      spec = File.read(File.join(root, 'spec/daemons/orders_spec.rb'))
      expect(spec).to include('#handle_order_placed')
    end
  end

  it 'refuses the names of shipped daemons, --force included' do
    in_generated_project do |root|
      base_before = File.read(File.join(root, 'lib/daemon/base.rb'))

      expect do
        capture_stdout do
          described_class.new(['base'], force: true).invoke_all
        end
      end.to raise_error(SystemExit).and(output(/"base" is a daemon the scaffold ships/).to_stderr)

      expect(File.read(File.join(root, 'lib/daemon/base.rb'))).to eq(base_before)
    end
  end

  it 'rejects a --channel that is not snake_case' do
    in_generated_project do
      expect do
        capture_stdout do
          described_class.new(['orders'], force: true, channel: 'order-placed').invoke_all
        end
      end.to raise_error(SystemExit).and(output(/invalid channel "order-placed"/).to_stderr)
    end
  end

  it 'aborts with a helpful message when not inside a roda-gen project' do
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        expect do
          capture_stdout do
            described_class.new(['heartbeat'], force: true).invoke_all
          end
        end.to raise_error(SystemExit).and(output(/doesn't look like a roda-gen project/).to_stderr)
      end
    end
  end
end
