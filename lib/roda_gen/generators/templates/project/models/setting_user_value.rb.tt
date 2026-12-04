# frozen_string_literal: true

class SettingUserValue < Sequel::Model
  set_primary_key %i[name account_id]
  unrestrict_primary_key # composite PK supplied at create time

  plugin :timestamps, update_on_create: true

  many_to_one :system_default, class: :SettingSystemDefault, key: :name
  many_to_one :account,        key: :account_id
  many_to_one :updated_by_account, class: :Account, key: :updated_by
end
