# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::Generators::Migration do
  it 'creates an empty change-block migration' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['add_email_to_accounts'], force: true).invoke_all
      end

      file = Dir[File.join(root, 'db/migrate/*_add_email_to_accounts.rb')].first
      expect(file).not_to be_nil
      body = File.read(file)
      expect(body).to include('Sequel.migration do')
      expect(body).to include('change do')
      # Skeleton, no schema operations
      expect(body).not_to include('create_table')
      expect(body).not_to include('alter_table')
    end
  end

  it 'numbers the migration past pre-existing migrations' do
    in_generated_project do |root|
      FileUtils.touch(File.join(root, 'db/migrate/099_existing.rb'))

      capture_stdout do
        described_class.new(['add_color_to_widgets'], force: true).invoke_all
      end

      expect(File.exist?(File.join(root, 'db/migrate/100_add_color_to_widgets.rb'))).to be true
    end
  end

  it 'rejects invalid migration names' do
    in_generated_project do
      expect do
        capture_stdout do
          described_class.new(['BadName'], force: true).invoke_all
        end
      end.to raise_error(SystemExit).and(output(/invalid migration name/).to_stderr)
    end
  end

  it 'aborts with a helpful message when not inside a roda-gen project' do
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        expect do
          capture_stdout do
            described_class.new(['add_email'], force: true).invoke_all
          end
        end.to raise_error(SystemExit).and(output(/doesn't look like a roda-gen project/).to_stderr)
      end
    end
  end
end
