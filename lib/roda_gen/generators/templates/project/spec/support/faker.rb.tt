# frozen_string_literal: true

require 'faker'

# Faker ships swedish_organisation_number but not personnummer
module Faker
  class IDNumber < Faker::Base
    class << self
      # 12-digit canonical YYYYMMDDNNNC with a Luhn check digit over YYMMDDNNN, so values pass
      # AccountProfile's validate as well as the DB regex
      def swedish_personal_identity_number(min_age: 0, max_age: 100)
        bd      = Faker::Date.birthday(min_age: min_age, max_age: max_age)
        century = bd.year / 100
        body    = format('%<yy>02d%<mm>02d%<dd>02d%<serial>03d',
                         yy: bd.year % 100, mm: bd.month, dd: bd.day, serial: rand(1000))
        "#{century}#{body}#{swedish_personal_identity_number_luhn_check_digit(body)}"
      end

      private

      def swedish_personal_identity_number_luhn_check_digit(body)
        sum = body.chars.each_with_index.sum do |c, i|
          p = c.to_i * (i.even? ? 2 : 1)
          p > 9 ? p - 9 : p
        end
        (10 - (sum % 10)) % 10
      end
    end
  end
end
