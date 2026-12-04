# frozen_string_literal: true

# At most one preferred row per country, enforced by the partial index
# country_languages_preferred_idx. Country[obj.country] / Language[obj.language]
class CountryLanguage < Sequel::Model
  set_primary_key %i[country language]
  unrestrict_primary_key # composite PK is the FK pair, both supplied at create time
end
