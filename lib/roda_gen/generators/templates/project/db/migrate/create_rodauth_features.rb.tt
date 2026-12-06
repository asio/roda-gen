# frozen_string_literal: true

# One table per enabled Rodauth feature, shapes from Rodauth's bundled migration generator
Sequel.migration do
  up do
    # Lockout
    create_table(:account_login_failures) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      Integer :number, null: false, default: 1
    end

    create_table(:account_lockouts) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :key, null: false
      # DEFAULT is mandatory, rodauth's set_deadline_value only fires on MySQL so the INSERT
      # leaves it empty. Interval must match account_lockouts_deadline_interval (1 day) in 57_rodauth.rb
      column :deadline, :timestamptz, null: false, default: Sequel.lit("CURRENT_TIMESTAMP + INTERVAL '1 day'")
      column :email_last_sent, :timestamptz
    end

    # Reset Password
    create_table(:account_password_reset_keys) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :key, null: false
      column :deadline, :timestamptz, null: false, default: Sequel.lit("CURRENT_TIMESTAMP + INTERVAL '1 day'")
      column :email_last_sent, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
    end

    # Verify Account
    create_table(:account_verification_keys) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :key, null: false
      column :requested_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :email_last_sent, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
    end

    # Verify Login Change
    create_table(:account_login_change_keys) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :key, null: false
      String :login, null: false
      column :deadline, :timestamptz, null: false, default: Sequel.lit("CURRENT_TIMESTAMP + INTERVAL '1 day'")
    end

    # Remember
    create_table(:account_remember_keys) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :key, null: false
      column :deadline, :timestamptz, null: false, default: Sequel.lit("CURRENT_TIMESTAMP + INTERVAL '14 days'")
    end

    # Active Sessions
    create_table(:account_active_session_keys) do
      foreign_key :account_id, :accounts, type: :Bignum
      String :session_id
      column :created_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :last_use, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      primary_key %i[account_id session_id]
    end

    # Account Expiration
    create_table(:account_activity_times) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      column :last_activity_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :last_login_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :expired_at, :timestamptz
    end

    # OTP
    create_table(:account_otp_keys) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :key, null: false
      Integer :num_failures, null: false, default: 0
      column :last_use, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
    end

    # OTP Unlock
    create_table(:account_otp_unlocks) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      Integer :num_successes, null: false, default: 1
      column :next_auth_attempt_after, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
    end

    # Recovery Codes
    create_table(:account_recovery_codes) do
      foreign_key :id, :accounts, type: :Bignum
      String :code
      primary_key %i[id code]
    end

    # WebAuthn (passkeys)
    create_table(:account_webauthn_user_ids) do
      foreign_key :id, :accounts, primary_key: true, type: :Bignum
      String :webauthn_id, null: false
    end

    create_table(:account_webauthn_keys) do
      foreign_key :account_id, :accounts, type: :Bignum
      String :webauthn_id
      String :public_key, null: false
      Integer :sign_count, null: false
      column :last_use, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      primary_key %i[account_id webauthn_id]
    end
  end

  down do
    drop_table :account_webauthn_keys
    drop_table :account_webauthn_user_ids
    drop_table :account_recovery_codes
    drop_table :account_otp_unlocks
    drop_table :account_otp_keys
    drop_table :account_activity_times
    drop_table :account_active_session_keys
    drop_table :account_remember_keys
    drop_table :account_login_change_keys
    drop_table :account_verification_keys
    drop_table :account_password_reset_keys
    drop_table :account_lockouts
    drop_table :account_login_failures
  end
end
