# frozen_string_literal: true

require 'open3'

RSpec.describe 'RACK_ENV whitelist (config/boot.rb)' do
  let(:project_root) { File.expand_path('../..', __dir__) }
  # -I. since modern Ruby drops "." from the default $LOAD_PATH
  let(:boot_ruby) { '-I. -rbundler/setup -rconfig/boot -e ""' }

  def boot_with(rack_env)
    Open3.capture2e({ 'RACK_ENV' => rack_env }, "ruby #{boot_ruby}", chdir: project_root)
  end

  it 'aborts with a clear error on an unknown RACK_ENV (e.g. "prod")' do
    out, status = boot_with('prod')
    expect(status.exitstatus).not_to eq(0)
    expect(out).to include('RACK_ENV="prod" is not recognised')
    expect(out).to include('development, test, production')
  end

  %w[development test production].each do |env|
    it "boots cleanly under RACK_ENV=#{env}" do
      _out, status = boot_with(env)
      expect(status.exitstatus).to eq(0)
    end
  end
end
