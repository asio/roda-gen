# frozen_string_literal: true

# Prefix dialed FROM this country to reach abroad (00 mostly, 011 from US/Canada), several per country
Sequel.migration do
  change do
    create_table(:country_exit_codes) do
      foreign_key :country,   :countries, type: String, null: false
      String      :exit_code, null: false

      primary_key [:country, :exit_code]
    end
  end
end
