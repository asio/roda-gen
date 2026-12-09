# frozen_string_literal: true

require 'shrine'
require 'shrine/storage/file_system'
require 'vips'

# Derivatives feed libvips raw user bytes. The loaders vips itself marks untrusted
# (PDF, SVG, the magick fallback, ...) have the CVE history, blocking them makes a
# blocked format raise Vips::Error, which the upload recipe already answers with
# "no thumb". Remove the line only for an app that must thumbnail those formats
Vips.block_untrusted(true)

# Outside public/, delivery goes through the authenticated serve_shrine_file route.
# Tests get Memory here, not in spec_helper: Shrine.inherited dups the registry,
# so a swap after an uploader class exists never reaches that class
Shrine.storages =
  if ENV['RACK_ENV'] == 'test'
    require 'shrine/storage/memory'
    {
      cache: Shrine::Storage::Memory.new,
      store: Shrine::Storage::Memory.new,
      trash: Shrine::Storage::Memory.new
    }
  else
    {
      cache: Shrine::Storage::FileSystem.new('upload', prefix: 'cache'),
      store: Shrine::Storage::FileSystem.new('upload', prefix: 'store'),
      # GDPR erasure parks files here instead of unlinking them, so a failed
      # erase transaction can move them back; the shrine-cleanup timer empties
      # it past file_cache_retention
      trash: Shrine::Storage::FileSystem.new('upload', prefix: 'trash')
    }
  end

Shrine.plugin :sequel
Shrine.plugin :determine_mime_type
Shrine.plugin :validation_helpers
Shrine.plugin :rack_file
Shrine.plugin :cached_attachment_data
Shrine.plugin :restore_cached_data
Shrine.plugin :derivatives
# Mounts nothing by itself, roda g upload mounts it at /<plural>/cache
Shrine.plugin :upload_endpoint
