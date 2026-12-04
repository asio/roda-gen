# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::Generators::Upload do
  it 'creates the uploader + model pair with an explicit require between them' do
    in_generated_project do |root|
      capture_stdout { described_class.new(['document'], force: true).invoke_all }

      uploader = File.read(File.join(root, 'models/document_uploader.rb'))
      expect(uploader).to include('class DocumentUploader < Shrine')
      expect(uploader).to include('validate_max_size')

      model = File.read(File.join(root, 'models/document.rb'))
      expect(model).to include("require_relative 'document_uploader'")
      expect(model).to include('include DocumentUploader::Attachment(:file)')
    end
  end

  it 'numbers the migration past the bundled ones and honours --plural' do
    in_generated_project do |root|
      capture_stdout { described_class.new(['box'], plural: 'boxes', force: true).invoke_all }

      migration = Dir[File.join(root, 'db/migrate/*_create_boxes.rb')].first
      expect(migration).not_to be_nil
      expect(File.basename(migration)).to match(/^\d{3}_create_boxes\.rb$/)
      expect(File.read(migration)).to include('create_table(:boxes)')
    end
  end

  it 'keeps two upload resources apart and shares one serving helper' do
    in_generated_project do |root|
      capture_stdout do
        described_class.new(['photo'],    force: true).invoke_all
        described_class.new(['document'], force: true).invoke_all
      end

      photos    = File.read(File.join(root, 'routes/photos.rb'))
      documents = File.read(File.join(root, 'routes/documents.rb'))
      expect(photos).to include("hash_branch('photos')")
      expect(documents).to include("hash_branch('documents')")
      expect(Dir[File.join(root, 'db/migrate/*_create_photos.rb')].size).to eq(1)
      expect(Dir[File.join(root, 'db/migrate/*_create_documents.rb')].size).to eq(1)

      # The route files registered the shared module instead of redefining it
      expect(photos).to include('plugin UploadServing')
      expect(photos).not_to include('def serve_shrine_file')
      expect(File.read(File.join(root, 'helpers/upload_serving.rb'))).to include('def serve_shrine_file')
    end
  end

  it 'creates the route, view and spec wired to /<plural>' do
    in_generated_project do |root|
      capture_stdout { described_class.new(['document'], force: true).invoke_all }

      route = File.read(File.join(root, 'routes/documents.rb'))
      expect(route).to include("hash_branch('documents')")
      expect(route).to include('DocumentUploader.upload_endpoint(:cache')
      expect(route).to include('serve_shrine_file(owned.call(id), r)')

      view = File.read(File.join(root, 'views/documents/index.erb'))
      expect(view).to include("render('./_upload_zone', locals: { url: '/documents/cache' })")
      expect(view).to include("csrf_tag('/documents')")

      spec = File.read(File.join(root, 'spec/web/documents_spec.rb'))
      expect(spec).to include("post '/en/documents/cache'")
    end
  end
end
