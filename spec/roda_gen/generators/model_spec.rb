# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::Generators::Model do
  it 'creates the model, model spec, and create_<plural> migration' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['user'], force: true).invoke_all
      end

      expect(File.exist?(File.join(root, 'models/user.rb'))).to be true
      expect(File.exist?(File.join(root, 'spec/models/user_spec.rb'))).to be true
      migration = Dir[File.join(root, 'db/migrate/*_create_users.rb')].first
      expect(migration).not_to be_nil
      expect(File.read(migration)).to include('create_table(:users)')
    end
  end

  it 'numbers the migration sequentially after the highest existing prefix' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['user'], force: true).invoke_all
      end

      migrations = Dir[File.join(root, 'db/migrate/*.rb')].map { |f| File.basename(f) }.sort
      # Default scaffolding ships 001_audit_log + 7 ISO reference migrations
      # (002–008) + 4 auth migrations (009–012) + 013_settings +
      # 014_push_subscriptions + 015_gdpr_requests, so the model generator
      # picks 016 next.
      expect(migrations).to include('001_create_audit_log.rb',
                                    '008_create_country_exit_codes.rb',
                                    '009_create_accounts.rb',
                                    '012_create_account_profiles.rb',
                                    '013_create_settings.rb',
                                    '014_create_push_subscriptions.rb',
                                    '015_create_gdpr_requests.rb',
                                    '016_create_users.rb')
    end
  end

  it 'continues the migration sequence past pre-existing migrations' do
    in_generated_project do |root|
      FileUtils.touch(File.join(root, 'db/migrate/042_existing.rb'))

      capture_stdout do
        described_class.new(['user'], force: true).invoke_all
      end

      expect(File.exist?(File.join(root, 'db/migrate/043_create_users.rb'))).to be true
    end
  end

  it 'reuses the existing migration filename on a --force re-run' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['user'], force: true).invoke_all
        described_class.new(['user'], force: true).invoke_all
      end

      migrations = Dir[File.join(root, 'db/migrate/*_create_users.rb')]
      expect(migrations.map { |f| File.basename(f) }).to eq(['016_create_users.rb'])
    end
  end

  it '--plural overrides the default pluralization' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['person'], force: true, plural: 'people').invoke_all
      end

      migration = Dir[File.join(root, 'db/migrate/*_create_people.rb')].first
      expect(migration).not_to be_nil
      expect(File.read(migration)).to include('create_table(:people)')
    end
  end

  it 'aborts with a helpful message when not inside a roda-gen project' do
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        expect do
          capture_stdout do
            described_class.new(['user'], force: true).invoke_all
          end
        end.to raise_error(SystemExit).and(output(/doesn't look like a roda-gen project/).to_stderr)
      end
    end
  end
end
