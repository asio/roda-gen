# frozen_string_literal: true

require 'spec_helper'
require 'yaml'

# locales/rodauth/ only checks OVERRIDE_LANGS (de/en/es/fr/it), sv/tru are full translations
# on rodauth-i18n's shape, not overrides
module LocaleParityHelpers
  # Not LOCALES_DIR, 30_i18n.rb defines that in the same process at test:all
  LOCALES_ROOT = File.expand_path('../locales', __dir__)

  OVERRIDE_LANGS = %i[de en es fr it].freeze

  module_function

  def flatten_keys(hash, prefix = '')
    hash.flat_map do |k, v|
      path = prefix.empty? ? k.to_s : "#{prefix}.#{k}"
      v.is_a?(Hash) ? flatten_keys(v, path) : [path]
    end
  end

  def keys_at(yaml_path, locale)
    data = YAML.safe_load_file(yaml_path)
    flatten_keys(data.fetch(locale.to_s)).sort
  end
end

# RSpec/DescribeClass: a YAML-file invariant across files, not a class
RSpec.describe 'locale parity' do # rubocop:disable RSpec/DescribeClass
  describe 'locales/*.yml (app strings)' do
    # An empty glob would produce zero examples and pass, so raise instead
    locales = Dir["#{LocaleParityHelpers::LOCALES_ROOT}/*.yml"]
              .map    { File.basename(it, '.yml').to_sym }
              .reject { it == :en }
    raise "no locale files found under #{LocaleParityHelpers::LOCALES_ROOT} — path probably wrong" if locales.empty?

    locales.each do |locale|
      it "#{locale}.yml has every key present in en.yml" do
        en_keys = LocaleParityHelpers.keys_at("#{LocaleParityHelpers::LOCALES_ROOT}/en.yml", :en)
        actual  = LocaleParityHelpers.keys_at("#{LocaleParityHelpers::LOCALES_ROOT}/#{locale}.yml", locale)
        missing = en_keys - actual
        expect(missing).to be_empty, "#{locale}.yml is missing #{missing.size} key(s): #{missing.join(', ')}"
      end
    end
  end

  describe 'locales/rodauth/*.yml (scaffold rodauth overrides)' do
    (LocaleParityHelpers::OVERRIDE_LANGS - %i[en]).each do |locale|
      it "rodauth/#{locale}.yml has every override key present in rodauth/en.yml" do
        en_keys = LocaleParityHelpers.keys_at("#{LocaleParityHelpers::LOCALES_ROOT}/rodauth/en.yml", :en)
        actual  = LocaleParityHelpers.keys_at("#{LocaleParityHelpers::LOCALES_ROOT}/rodauth/#{locale}.yml", locale)
        missing = en_keys - actual
        expect(missing).to be_empty, "rodauth/#{locale}.yml is missing #{missing.size} key(s): #{missing.join(', ')}"
      end
    end
  end
end
