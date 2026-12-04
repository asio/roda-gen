# frozen_string_literal: true

# IANA zone is the PK, Country[obj.country] for the parent
class CountryTimeZone < Sequel::Model
  set_primary_key :time_zone
  unrestrict_primary_key # natural string PK (the IANA name), supplied at create time
end
