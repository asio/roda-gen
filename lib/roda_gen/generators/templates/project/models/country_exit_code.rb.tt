# frozen_string_literal: true

# Prefix dialed from this country to reach abroad, several per country (carrier alternatives)
class CountryExitCode < Sequel::Model
  set_primary_key %i[country exit_code]
  unrestrict_primary_key # composite PK is FK + exit code, both supplied at create time
end
