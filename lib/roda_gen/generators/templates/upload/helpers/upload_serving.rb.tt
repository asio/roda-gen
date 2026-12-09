# frozen_string_literal: true

require 'json'
require 'securerandom'

# Shared plumbing for every `roda g upload` resource. Each generated
# routes file registers it with `plugin UploadServing`; re-registering
# is a no-op, so any number of upload resources share one copy.
module UploadServing
  # Checked at the upload endpoint and again at assign, since the cached-file
  # JSON replays through the form and hidden fields are client data
  def self.safe_relative_path?(path)
    path.length.between?(1, 512) && !path.start_with?('/') && !path.split('/').include?('..')
  end

  # files[] holds cached-file JSON from upload.js or raw multipart entries from
  # the <noscript> input; only the JSON names a pre-existing cache id, and that
  # id must carry the account prefix the endpoint minted
  def self.cache_owned?(entry, account_id)
    return true if !entry.is_a?(String) || entry.empty?

    JSON.parse(entry)['id'].to_s.start_with?("#{account_id}/")
  rescue JSON::ParserError
    false
  end

  # GDPR erasure parks files in :trash instead of unlinking them — a
  # same-filesystem rename, so restore! can undo it when the erase
  # transaction fails. The shrine-cleanup timer empties trash past
  # file_cache_retention; a missing file is already gone, not an error
  def self.trash!(uploaded_file)
    Shrine.storages[:trash].upload(uploaded_file, trash_id(uploaded_file), move: true)
    # A storage without move support (Memory in the test env) copies instead
    uploaded_file.delete if uploaded_file.exists?
  rescue Errno::ENOENT, Shrine::FileNotFound
    nil
  end

  def self.restore!(uploaded_file)
    trashed = Shrine.uploaded_file(storage: :trash, id: trash_id(uploaded_file))
    uploaded_file.storage.upload(trashed, uploaded_file.id, move: true)
    trashed.delete if trashed.exists?
  rescue Errno::ENOENT, Shrine::FileNotFound
    nil
  end

  # The origin storage rides in the trash path so restore! stays a rename
  def self.trash_id(uploaded_file)
    "#{uploaded_file.storage_key}/#{uploaded_file.id}"
  end

  # The account prefix is what cache_owned? checks, the random part is the
  # unguessability Shrine's default location gives, the extension survives
  # sanitised so metadata extraction keeps working
  def self.minted_location(request)
    account = CurrentAccountHelper.lookup(request.env)
    ext     = File.extname(request.params['file'][:filename].to_s)[/\A\.[A-Za-z0-9]{1,10}\z/].to_s
    "#{account.id}/#{SecureRandom.hex(30)}#{ext}"
  end

  module InstanceMethods
    # Cap from file_upload_max_size, Shrine answers 413 above it, a folder
    # drop's path is kept as metadata once sanitised. The cache location is
    # minted under the uploader's account id so a leaked id never attaches
    # for anyone else
    def direct_upload_options
      {
        max_size:       Settings.for_system('file_upload_max_size').to_i,
        upload_context: lambda do |request|
          context = { location: UploadServing.minted_location(request) }
          path    = request.params['relative_path'].to_s
          context[:metadata] = { 'relative_path' => path } if UploadServing.safe_relative_path?(path)
          context
        end
      }
    end

    # Prod hands off to Caddy with X-Accel-Redirect so no Puma worker streams the file, dev streams inline.
    # The /upload prefix is the storage directory on disk, not a route
    def serve_shrine_file(record, request, derivative: nil)
      request.halt 404 unless record
      io = derivative ? record.file(derivative) : record.file
      request.halt 404 unless io

      upload_headers!(io, disposition: derivative ? 'inline' : 'attachment')
      if self.class.production?
        response['X-Accel-Redirect'] = "/upload/#{io.storage_key}/#{io.id}"
      else
        response.write(io.read)
      end
    end

    # An original is user content and only ever downloads, serving it inline would
    # publish it as a same-origin page (stored XSS); a derivative is the app's own
    # Vips output and may render. sandbox and nosniff keep the response inert even
    # if a project widens inline serving later.
    # filename is user supplied, strip quote, CR and LF so Content-Disposition cannot be split
    def upload_headers!(io, disposition:)
      safe_name = (io.original_filename || 'file').gsub(/["\r\n]/, '_')
      response['Content-Type']            = io.mime_type || 'application/octet-stream'
      response['Content-Disposition']     = %(#{disposition}; filename="#{safe_name}")
      response['X-Content-Type-Options']  = 'nosniff'
      response['Content-Security-Policy'] = 'sandbox'
    end
  end
end
