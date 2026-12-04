# frozen_string_literal: true

require 'spec_helper'

RSpec.describe RodaGen::AppName do
  describe 'validation' do
    %w[my_app app1 a_b_c x].each do |valid|
      it "accepts #{valid.inspect}" do
        expect { described_class.new(valid) }.not_to raise_error
      end
    end

    [
      ['MyApp',   'camelCase rejected'],
      ['my-app',  'dashes rejected'],
      ['1app',    'leading digit rejected'],
      ['_app',    'leading underscore rejected'],
      ['my__app', 'double underscore rejected'],
      ['my_',     'trailing underscore rejected'],
      ['',        'empty rejected']
    ].each do |raw, desc|
      it desc.to_s do
        expect { described_class.new(raw) }
          .to raise_error(RodaGen::AppName::InvalidName, /must match/)
      end
    end

    RodaGen::AppName::RESERVED.each do |word|
      it "rejects reserved word #{word.inspect}" do
        expect { described_class.new(word) }
          .to raise_error(RodaGen::AppName::InvalidName, /reserved/)
      end
    end
  end

  describe 'casings' do
    subject(:name) { described_class.new('my_app') }

    it '#snake returns the underscore form' do
      expect(name.snake).to eq('my_app')
    end

    it '#camel returns the CamelCase form' do
      expect(name.camel).to eq('MyApp')
    end

    it '#human returns the title-cased form' do
      expect(name.human).to eq('My App')
    end

    it '#dash returns the dash form' do
      expect(name.dash).to eq('my-app')
    end

    it 'handles single-word names' do
      single = described_class.new('blog')
      expect(single.snake).to eq('blog')
      expect(single.camel).to eq('Blog')
      expect(single.human).to eq('Blog')
      expect(single.dash).to eq('blog')
    end

    it 'handles multi-word names' do
      multi = described_class.new('a_b_c')
      expect(multi.camel).to eq('ABC')
      expect(multi.human).to eq('A B C')
    end
  end
end
