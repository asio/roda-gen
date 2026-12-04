# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:push_subscriptions) do
      primary_key :id
      foreign_key :account_id, :accounts, type: :Bignum, null: false, on_delete: :cascade
      # From PushManager.subscribe(), the push service URL and the client keys WebPush encrypts to
      String   :endpoint,   null: false, unique: true
      String   :p256dh,     null: false
      String   :auth_key,   null: false
      DateTime :created_at, null: false, default: Sequel::CURRENT_TIMESTAMP
      index :account_id
    end
  end
end
