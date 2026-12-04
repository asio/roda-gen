# frozen_string_literal: true

# RBAC. An account has a privilege via a direct grant or a role that holds it.
# Seeds below are dataset inserts, so the lib/rbac_audit.rb hooks don't fire, by design
Sequel.migration do
  up do
    create_table(:roles) do
      String :role, primary_key: true
      String :description
    end

    create_table(:privileges) do
      String :privilege, primary_key: true
      String :description
    end

    create_table(:account_roles) do
      foreign_key :account_id, :accounts, type: :Bignum, null: false
      foreign_key :role_id,    :roles,    type: :text,   null: false
      primary_key %i[account_id role_id]
    end

    create_table(:role_privileges) do
      foreign_key :role_id,      :roles,      type: :text, null: false
      foreign_key :privilege_id, :privileges, type: :text, null: false
      primary_key %i[role_id privilege_id]
    end

    create_table(:account_privileges) do
      foreign_key :account_id,   :accounts,   type: :Bignum, null: false
      foreign_key :privilege_id, :privileges, type: :text,   null: false
      primary_key %i[account_id privilege_id]
    end

    self[:roles].multi_insert([
      { role: 'admin', description: 'Full access; every privilege granted by default'  },
      { role: 'user',  description: 'Standard end user; no privileges granted by default' }
    ])

    self[:privileges].multi_insert([
      { privilege: 'accounts.read',        description: 'View other accounts'        },
      { privilege: 'accounts.update',      description: 'Edit other accounts'        },
      { privilege: 'accounts.delete',      description: 'Close other accounts'       },
      { privilege: 'accounts.impersonate', description: 'Sign in as another account' },
      { privilege: 'accounts.unlock',      description: 'Unlock a locked account'    },
      { privilege: 'flags.read',           description: 'View feature flags'                     },
      { privilege: 'flags.manage',         description: 'Change feature flags (enable/disable/%)' }
    ])

    self[:role_privileges].multi_insert([
      { role_id: 'admin', privilege_id: 'accounts.read'        },
      { role_id: 'admin', privilege_id: 'accounts.update'      },
      { role_id: 'admin', privilege_id: 'accounts.delete'      },
      { role_id: 'admin', privilege_id: 'accounts.impersonate' },
      { role_id: 'admin', privilege_id: 'accounts.unlock'      },
      { role_id: 'admin', privilege_id: 'flags.read'           },
      { role_id: 'admin', privilege_id: 'flags.manage'         }
    ])
  end

  down do
    drop_table :account_privileges
    drop_table :role_privileges
    drop_table :account_roles
    drop_table :privileges
    drop_table :roles
  end
end
