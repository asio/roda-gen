# frozen_string_literal: true

# ISO 4217 currency lookup, alpha-3 PK (SEK)
Sequel.migration do
  change do
    create_table(:currencies) do
      String :iso_code,    primary_key: true
      String :description, null: false
      String :name,        null: false
    end
  end
end
