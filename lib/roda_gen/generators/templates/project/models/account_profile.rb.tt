# frozen_string_literal: true

# Created by 57_rodauth.rb's after_create_account hook, same transaction as the account
class AccountProfile < Sequel::Model
  # PK is the FK to accounts.id, set from Rodauth's account_id, never from params
  unrestrict_primary_key

  many_to_one :account, key: :account_id

  def full_name
    "#{first_name} #{last_name}".strip
  end

  # nil on a malformed column, CHECK stops new writes but imported rows may differ
  def birthdate
    Date.parse(personal_identity_number[0, 8]) if personal_identity_number&.match?(/\A\d{12}\z/)
  rescue Date::Error
    nil
  end

  # auto_validations only gives validates_not_null, which lets "" through
  # Same field set as before_create_account in 57_rodauth.rb, keep in sync
  REQUIRED_PRESENCE = %i[
    first_name last_name address postal_code city
    country language time_zone mobile_number
    personal_identity_number
  ].freeze

  def validate
    super
    # message: resolved per call so the current I18n.locale applies
    validates_presence REQUIRED_PRESENCE, message: I18n.t('validation.must_not_be_blank')

    pin = personal_identity_number
    # errors[:field] is nil, not [], when the field is clean
    return if errors[:personal_identity_number]&.any?
    return errors.add(:personal_identity_number, 'must be 12 digits') unless pin.match?(/\A\d{12}\z/)
    return errors.add(:personal_identity_number, 'starts with an invalid date') unless birthdate

    errors.add(:personal_identity_number, 'check digit is invalid') unless personal_identity_number_luhn_valid?
  end

  # Swedish personnummer check digit, Luhn over the last 10 digits
  def personal_identity_number_luhn_valid?
    digits = personal_identity_number[2, 10].chars.map(&:to_i)
    total = digits.each_with_index.sum do |digit, i|
      doubled = i.even? ? digit * 2 : digit
      doubled > 9 ? doubled - 9 : doubled
    end
    (total % 10).zero?
  end

  # Before validation so presence sees the canonical value, a bare "()" would pass otherwise
  def before_validation
    self.mobile_number = canon_phone_number(mobile_number)
    super
  end

  # "070-123 45 67" with country "SE" becomes "+46701234567", an unseeded
  # country_calling_codes logs and returns the digits as-is
  def canon_phone_number(raw)
    return nil unless raw

    # Keep digits and "+", drop any "+" that is not leading
    number = raw.gsub(/[^0-9+]/, '').gsub(/(.)\+/, '\1')
    return '' if number.empty?

    number.start_with?('+') ? canonicalize_international(number) : canonicalize_local(number)
  end

  private

  def canonicalize_local(number)
    calling_code, trunc_code = CountryCallingCode
                               .where(country: country)
                               .get(%i[calling_code trunc_code])

    unless calling_code
      DB.loggers.first&.warn("country_calling_codes has no row for #{country.inspect}")
      return number
    end

    strip_exit_code(number) || prepend_calling_code(number, calling_code, trunc_code)
  end

  # User typed the international dial prefix ("00", "011") instead of "+"
  def strip_exit_code(number)
    CountryExitCode.where(country: country).select_map(:exit_code).each do |code|
      return "+#{number[code.size..]}" if number.start_with?(code)
    end
    nil
  end

  def prepend_calling_code(number, calling_code, trunc_code)
    number = number[trunc_code.size..] if trunc_code && number.start_with?(trunc_code)
    "+#{calling_code}#{number}"
  end

  # Longest known 1-3 digit calling code wins, then a stray trunk digit after it
  # is stripped ("+460701234567" becomes "+46701234567" when SE's trunc is "0")
  def canonicalize_international(number)
    digits = number[1..]
    row = DB.fetch(<<~SQL, digits).first
      SELECT calling_code, trunc_code
        FROM country_calling_codes
        JOIN (SELECT substring(? FROM 1 FOR generate_series) AS calling_code, generate_series
                FROM generate_series(1, 3)) AS prefixes USING (calling_code)
        ORDER BY generate_series DESC, country
        LIMIT 1
    SQL
    return number unless row

    number.sub(/\A(\+#{Regexp.escape(row[:calling_code])})#{Regexp.escape(row[:trunc_code] || '')}/, '\1')
  end
end
