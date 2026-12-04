# frozen_string_literal: true

# ISO 639-1 language lookup, alpha-2 PK (sv)
Sequel.migration do
  change do
    create_table(:languages) do
      String :iso_code, primary_key: true
      String :name,     null: false
    end
  end
end
