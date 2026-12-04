# frozen_string_literal: true

require 'spec_helper'

RSpec.describe AccountProfile do
  describe '#full_name' do
    it 'joins first_name and last_name with a space' do
      profile = described_class.new(first_name: 'Ada', last_name: 'Lovelace')
      expect(profile.full_name).to eq('Ada Lovelace')
    end

    it 'strips trailing whitespace when last_name is blank' do
      profile = described_class.new(first_name: 'Ada', last_name: '')
      expect(profile.full_name).to eq('Ada')
    end
  end

  describe '#birthdate' do
    let(:profile) { described_class.new }

    it 'returns the Date parsed from the first 8 digits of a valid PIN' do
      profile.personal_identity_number = '198001011234'
      expect(profile.birthdate).to eq(Date.new(1980, 1, 1))
    end

    it 'returns nil when personal_identity_number is nil' do
      profile.personal_identity_number = nil
      expect(profile.birthdate).to be_nil
    end

    it 'returns nil when personal_identity_number is not 12 digits' do
      profile.personal_identity_number = '198001'
      expect(profile.birthdate).to be_nil
    end

    it 'returns nil when 12-digit PIN starts with an invalid calendar date (rescue Date::Error)' do
      # Passes the 12-digit check so Date.parse runs, month 13 raises
      profile.personal_identity_number = '202513320000'
      expect(profile.birthdate).to be_nil
    end
  end

  describe '#validate' do
    # country 'SE' keeps the phone canonicalizer happy in before_save
    def build(pin)
      described_class.new(
        first_name: 'A', last_name: 'B', address: 'x', postal_code: 'x', city: 'x',
        country: 'SE', language: 'sv', time_zone: 'Europe/Stockholm',
        mobile_number: '0701234567', personal_identity_number: pin
      )
    end

    it 'accepts a valid PIN (date + Luhn both pass)' do
      profile = build(Faker::IDNumber.swedish_personal_identity_number)
      expect(profile.valid?).to be true
    end

    it 'rejects a PIN that is not 12 digits' do
      profile = build('198001011')
      profile.valid?
      expect(profile.errors[:personal_identity_number]).to include('must be 12 digits')
    end

    it 'rejects a nil PIN with must_not_be_blank (REQUIRED_PRESENCE covers the field)' do
      profile = build(nil)
      profile.valid?
      expect(profile.errors[:personal_identity_number]).to include(I18n.t('validation.must_not_be_blank'))
    end

    it 'rejects a 12-digit PIN whose date prefix is invalid' do
      profile = build('202513320000')
      profile.valid?
      expect(profile.errors[:personal_identity_number]).to include('starts with an invalid date')
    end

    it 'rejects a PIN whose date is valid but Luhn check digit is wrong' do
      # Real date, check digit fails mod-10
      profile = build('198001011230')
      profile.valid?
      expect(profile.errors[:personal_identity_number]).to include('check digit is invalid')
    end
  end

  describe '#validate — presence (auto_validations alone lets blanks through)' do
    def build_valid
      described_class.new(
        first_name: 'A', last_name: 'B', address: 'x', postal_code: 'x', city: 'x',
        country: 'SE', language: 'sv', time_zone: 'Europe/Stockholm',
        mobile_number: '0701234567', personal_identity_number: '198001019876'
      )
    end

    (AccountProfile::REQUIRED_PRESENCE - %i[personal_identity_number]).each do |field|
      it "rejects an empty string for #{field}" do
        profile = build_valid
        profile.send("#{field}=", '')
        expect(profile.valid?).to be false
        expect(profile.errors[field]).to include(I18n.t('validation.must_not_be_blank'))
      end

      it "rejects nil for #{field}" do
        profile = build_valid
        profile.send("#{field}=", nil)
        expect(profile.valid?).to be false
        expect(profile.errors[field]).to include(I18n.t('validation.must_not_be_blank'))
      end
    end

    it 'rejects an empty personal_identity_number with must_not_be_blank' do
      profile = build_valid
      profile.personal_identity_number = ''
      expect(profile.valid?).to be false
      expect(profile.errors[:personal_identity_number]).to include(I18n.t('validation.must_not_be_blank'))
    end

    # canon_phone_number runs in before_validation, so "()" strips to "" before validates_presence sees it
    it 'rejects a punctuation-only mobile_number after canonicalisation' do
      profile = build_valid
      profile.mobile_number = '()'
      expect(profile.valid?).to be false
      expect(profile.errors[:mobile_number]).to include(I18n.t('validation.must_not_be_blank'))
    end
  end

  describe '#canon_phone_number' do
    context 'with no country calling code on file (country = ZZ, unseeded)' do
      let(:profile) { described_class.new(country: 'ZZ') }

      it 'returns nil for nil input (preserves optional NULLs)' do
        expect(profile.canon_phone_number(nil)).to be_nil
      end

      it 'returns "" for input that strips to no digits' do
        expect(profile.canon_phone_number('  ()  ')).to eq('')
      end

      it 'returns the digits unchanged when no calling code is known for the country' do
        expect(profile.canon_phone_number('0701234567')).to eq('0701234567')
      end

      it 'leaves a "+CC<digits>" form alone when no calling code matches' do
        # 999 is not a seeded calling code for any country
        expect(profile.canon_phone_number('+999701234567')).to eq('+999701234567')
      end

      it 'warns through DB.loggers.first when no calling code is known for the country' do
        # DB.logger is never set, so DB.loggers.first is nil in specs and the &. nil branch is
        # covered above. Stub a logger for the truthy branch
        logger = instance_double(Logger, warn: nil)
        allow(DB).to receive(:loggers).and_return([logger])
        expect(profile.canon_phone_number('0701234567')).to eq('0701234567')
        expect(logger).to have_received(:warn).with(/has no row for "ZZ"/)
      end
    end

    context 'with seed data for SE (calling 46, trunc 0, exit 00)' do
      let(:profile) { described_class.new(country: 'SE') }

      it 'canonicalises a local number (strips trunk 0, prepends +46)' do
        expect(profile.canon_phone_number('0701234567')).to eq('+46701234567')
      end

      it 'strips a leading exit code when present' do
        expect(profile.canon_phone_number('0046701234567')).to eq('+46701234567')
      end

      it 'strips formatting (dashes, spaces) before looking up the country' do
        expect(profile.canon_phone_number('070-123 45 67')).to eq('+46701234567')
      end

      it 'strips a stray trunk digit immediately after +CC (defensive)' do
        expect(profile.canon_phone_number('+460701234567')).to eq('+46701234567')
      end

      it 'leaves a well-formed "+CC<digits>" unchanged' do
        expect(profile.canon_phone_number('+46701234567')).to eq('+46701234567')
      end
    end
  end
end
