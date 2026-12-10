# frozen_string_literal: true

# Every setting name needs a row here, Settings.for_system / for_user return nil otherwise
class SettingSystemDefault < Sequel::Model
  set_primary_key :name
  unrestrict_primary_key

  plugin :timestamps, update_on_create: true

  one_to_many :user_values, class: :SettingUserValue, key: :name

  # The Settings memo must not serve a stale value after an admin change
  def after_save
    super
    Settings.invalidate!(name)
  end

  def after_destroy
    super
    Settings.invalidate!(name)
  end
end
