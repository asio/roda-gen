# frozen_string_literal: true

# IANA time zone (Europe/Stockholm) to country (SE), one row per zone
Sequel.migration do
  change do
    create_table(:country_time_zones) do
      String      :time_zone, primary_key: true
      foreign_key :country,   :countries, type: String
    end
  end
end
