# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::CLI do
  describe 'version subcommand' do
    it 'prints RodaGen::VERSION' do
      expect { described_class.start(%w[version]) }.to output("#{RodaGen::VERSION}\n").to_stdout
    end

    it 'is aliased as -v' do
      expect { described_class.start(%w[-v]) }.to output("#{RodaGen::VERSION}\n").to_stdout
    end

    it 'is aliased as --version' do
      expect { described_class.start(%w[--version]) }.to output("#{RodaGen::VERSION}\n").to_stdout
    end
  end

  describe 'top-level prefix resolution' do
    it 'resolves a single-letter unique prefix' do
      out = capture_stdout do
        described_class.start(%w[g help])
      end
      # `g` → `generate`; `generate help` lists the subcommands.
      expect(out).to include('project', 'daemon', 'model', 'migration', 'route')
    end

    it 'resolves a multi-letter unique prefix' do
      out = capture_stdout do
        described_class.start(%w[gener help])
      end
      expect(out).to include('project', 'daemon', 'model', 'migration', 'route')
    end

    it 'leaves exact command names alone' do
      expect { described_class.start(%w[version]) }.to output("#{RodaGen::VERSION}\n").to_stdout
    end

    it 'does not interfere with flag-style first args' do
      expect { described_class.start(%w[-v]) }.to output("#{RodaGen::VERSION}\n").to_stdout
    end
  end

  describe 'generate project argument errors' do
    it 'fails fast on an invalid app name' do
      expect { described_class.start(%w[generate project BadName]) }
        .to output(/must match/).to_stderr.and raise_error(SystemExit)
    end

    it 'fails fast on a reserved app name' do
      expect { described_class.start(%w[generate project vendor]) }
        .to output(/reserved/).to_stderr.and raise_error(SystemExit)
    end

    it 'works via the `g` prefix alias' do
      expect { described_class.start(%w[g project BadName]) }
        .to output(/must match/).to_stderr.and raise_error(SystemExit)
    end
  end

  def capture_stdout
    out = StringIO.new
    orig = $stdout
    $stdout = out
    yield
    out.string
  ensure
    $stdout = orig
  end
end
