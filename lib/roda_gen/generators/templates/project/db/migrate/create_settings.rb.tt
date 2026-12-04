# frozen_string_literal: true

# Two-tier cascade, setting_user_values falls back to setting_system_defaults.
# updated_at is set by Sequel's :timestamps plugin, not a trigger
Sequel.migration do
  up do
    create_table(:setting_system_defaults) do
      String :name, primary_key: true
      column :value, :jsonb, null: false
      String :description
      column :created_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :updated_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
    end

    create_table(:setting_user_values) do
      foreign_key :name, :setting_system_defaults, type: String, null: false,
                  on_update: :cascade, on_delete: :cascade
      foreign_key :account_id, :accounts, type: :Bignum, null: false
      column      :value,      :jsonb,    null: false
      foreign_key :updated_by, :accounts, type: :Bignum
      column      :updated_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      primary_key %i[name account_id]
    end

    # STABLE + LANGUAGE sql so the planner can inline. Unregistered names return NULL
    run <<~SQL
      CREATE OR REPLACE FUNCTION get_system_setting(_name text) RETURNS jsonb
      LANGUAGE sql STABLE AS $$
        SELECT value FROM setting_system_defaults WHERE name = _name
      $$;

      CREATE OR REPLACE FUNCTION get_user_setting(_name text, _account_id bigint)
      RETURNS jsonb LANGUAGE sql STABLE AS $$
        SELECT COALESCE(
          (SELECT value FROM setting_user_values WHERE name = _name AND account_id = _account_id),
          get_system_setting(_name)
        )
      $$;

      -- NULL instead of raising on non-interval strings. The EXCEPTION block implies
      -- a subtransaction per call, fine for boot-time reads, not for a request hot path
      CREATE OR REPLACE FUNCTION try_interval(_str text) RETURNS interval
      LANGUAGE plpgsql IMMUTABLE AS $$
      BEGIN
        RETURN _str::interval;
      EXCEPTION WHEN OTHERS THEN
        RETURN NULL;
      END;
      $$;
    SQL
  end

  down do
    run 'DROP FUNCTION IF EXISTS try_interval(text)'
    run 'DROP FUNCTION IF EXISTS get_user_setting(text, bigint)'
    run 'DROP FUNCTION IF EXISTS get_system_setting(text)'
    drop_table :setting_user_values
    drop_table :setting_system_defaults
  end
end
