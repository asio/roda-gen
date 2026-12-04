# frozen_string_literal: true

# At most one preferred language per country, enforced by the partial unique index
Sequel.migration do
  change do
    create_table(:country_languages) do
      foreign_key :country,   :countries, type: String, null: false
      foreign_key :language,  :languages, type: String, null: false
      TrueClass   :preferred, null: false

      primary_key [:country, :language]
    end

    add_index :country_languages, :country,
              unique: true,
              where: { preferred: true },
              name: :country_languages_preferred_idx
  end
end
