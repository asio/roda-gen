# frozen_string_literal: true

# ISO 3166-1 country lookup, alpha-2 PK (SE). Created empty, seeded by db/seeds.rb
Sequel.migration do
  change do
    create_table(:countries) do
      String  :iso_code,    primary_key: true
      String  :iso3_code,   null: false
      Integer :iso_numeric, null: false
      String  :name,        null: false
    end
  end
end
