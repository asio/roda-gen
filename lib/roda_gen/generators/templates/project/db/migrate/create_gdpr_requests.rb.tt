# frozen_string_literal: true

# Queue for GDPR data-subject requests, drained by lib/daemon/gdpr_worker.rb as the
# app role since the web role that enqueues may not read or redact audit_log
Sequel.migration do
  up do
    create_table(:gdpr_request_types) do
      String :type, primary_key: true
      String :description
    end
    self[:gdpr_request_types].multi_insert([
      { type: 'export', description: 'Art. 15/20 data export' },
      { type: 'erase',  description: 'Art. 17 erasure'        }
    ])

    create_table(:gdpr_request_statuses) do
      String :status, primary_key: true
      String :description
    end
    self[:gdpr_request_statuses].multi_insert([
      { status: 'pending', description: 'Queued'                            },
      { status: 'done',    description: 'Fulfilled'                         },
      { status: 'failed',  description: 'Errored — see gdpr_requests.error' }
    ])

    create_table(:gdpr_requests) do
      primary_key :gdpr_request_id
      foreign_key :account_id, :accounts, type: :Bignum, null: false, on_delete: :cascade
      foreign_key :type,   :gdpr_request_types,    type: String, null: false
      foreign_key :status, :gdpr_request_statuses, type: String, null: false, default: 'pending'
      column :requested_at, :timestamptz, null: false, default: Sequel::CURRENT_TIMESTAMP
      column :processed_at, :timestamptz
      String :error
      index %i[status gdpr_request_id]
    end
  end

  down do
    drop_table :gdpr_requests
    drop_table :gdpr_request_statuses
    drop_table :gdpr_request_types
  end
end
