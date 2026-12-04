# frozen_string_literal: true

# ISO 639-1 language (alpha-2 PK)
class Language < Sequel::Model
  set_primary_key :iso_code
  unrestrict_primary_key # natural string PK (the ISO code), supplied at create time

  one_to_many  :country_languages, key: :language
  many_to_many :countries,
               left_key:   :language,
               right_key:  :country,
               join_table: :country_languages
end
