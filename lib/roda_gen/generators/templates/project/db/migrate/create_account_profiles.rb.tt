# frozen_string_literal: true

# 1:1 with accounts, filled by Rodauth's after_create_account hook.
# FKs into the ISO reference tables, run rake db:seed before signing up real users
Sequel.migration do
  up do
    create_table(:genders) do
      String :gender, primary_key: true
      String :description
    end
    self[:genders].multi_insert([
      { gender: 'male',       description: 'Male'       },
      { gender: 'female',     description: 'Female'     },
      { gender: 'non_binary', description: 'Non-binary' }
    ])

    create_table(:account_profiles) do
      foreign_key :account_id, :accounts, primary_key: true, type: :Bignum

      String :first_name,  null: false
      String :last_name,   null: false
      String :address,     null: false
      String :postal_code, null: false
      String :city,        null: false

      foreign_key :country,   :countries,          type: String, null: false
      foreign_key :language,  :languages,          type: String, null: false
      foreign_key :time_zone, :country_time_zones, type: String, null: false

      String :mobile_number, null: false
      # Swedish personnummer, canonical 12 digits (YYYYMMDDNNNC). CHECK is shape-only,
      # the model adds date validity + Luhn on top
      String :personal_identity_number,  size: 12, fixed: true, null: false, unique: true
      constraint(:account_profiles_personal_identity_number_chk,
                 Sequel.lit("personal_identity_number ~ '^[0-9]{12}$'"))
      foreign_key :gender, :genders, type: String   # NULL = prefer not to say

      column :created_at,    :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :last_modified, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
    end

    run <<~SQL
      CREATE OR REPLACE FUNCTION set_account_profiles_last_modified()
      RETURNS trigger
      LANGUAGE plpgsql
      AS $$
      BEGIN
        NEW.last_modified := CURRENT_TIMESTAMP;
        RETURN NEW;
      END;
      $$;

      CREATE TRIGGER set_account_profiles_last_modified
        BEFORE UPDATE ON account_profiles
        FOR EACH ROW
        EXECUTE PROCEDURE set_account_profiles_last_modified();
    SQL
  end

  down do
    run 'DROP TRIGGER IF EXISTS set_account_profiles_last_modified ON account_profiles'
    run 'DROP FUNCTION IF EXISTS set_account_profiles_last_modified()'
    drop_table :account_profiles
    drop_table :genders
  end
end
