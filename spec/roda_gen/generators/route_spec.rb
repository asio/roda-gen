# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::Generators::Route do
  it 'creates route, index/show views, and web spec' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['user'], force: true).invoke_all
      end

      expect(File.exist?(File.join(root, 'routes/users.rb'))).to be true
      expect(File.exist?(File.join(root, 'views/users/index.erb'))).to be true
      expect(File.exist?(File.join(root, 'views/users/show.erb'))).to be true
      expect(File.exist?(File.join(root, 'spec/web/users_spec.rb'))).to be true
    end
  end

  it '--plural overrides the default pluralization in route + views' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['person'], force: true, plural: 'people').invoke_all
      end

      expect(File.exist?(File.join(root, 'routes/people.rb'))).to be true
      expect(File.exist?(File.join(root, 'views/people/index.erb'))).to be true
      expect(File.exist?(File.join(root, 'views/people/show.erb'))).to be true
      expect(File.exist?(File.join(root, 'spec/web/people_spec.rb'))).to be true
    end
  end

  it 'interpolates the host app class into the route' do
    in_generated_project('myapp') do |root|
      capture_stdout do
        described_class.new(['user'], force: true).invoke_all
      end

      expect(File.read(File.join(root, 'routes/users.rb'))).to include('class Myapp')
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
