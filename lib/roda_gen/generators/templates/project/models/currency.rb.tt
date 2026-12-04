# frozen_string_literal: true

# ISO 4217 currency (alpha-3 PK)
class Currency < Sequel::Model
  set_primary_key :iso_code
  unrestrict_primary_key # natural string PK (the ISO code), supplied at create time
end
