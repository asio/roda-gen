# frozen_string_literal: true

# Calling code per country (SE 46). trunc_code is the national trunk digit
# dropped when dialing from abroad (0 for Sweden)
Sequel.migration do
  change do
    create_table(:country_calling_codes) do
      foreign_key :country,      :countries, type: String, null: false
      String      :calling_code, null: false
      String      :trunc_code

      primary_key [:country]
    end
  end
end
