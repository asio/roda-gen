# frozen_string_literal: true

# ISO 3166-1 country (alpha-2 PK). Children have no many_to_one :country, it would
# collide with the country column accessor, use Country[obj.country]
class Country < Sequel::Model
  set_primary_key :iso_code
  unrestrict_primary_key # natural string PK (the ISO code), supplied at create time

  one_to_many  :country_languages, key: :country
  many_to_many :languages,
               left_key:   :country,
               right_key:  :language,
               join_table: :country_languages
  one_to_many  :country_time_zones, key: :country
  one_to_one   :country_calling_code, key: :country
  one_to_many  :country_exit_codes, key: :country
end
