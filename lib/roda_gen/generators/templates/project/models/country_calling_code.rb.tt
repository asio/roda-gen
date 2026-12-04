# frozen_string_literal: true

# One row per country, Country[obj.country] for the parent
class CountryCallingCode < Sequel::Model
  set_primary_key :country
  unrestrict_primary_key # PK is the country FK, supplied at create time
end
