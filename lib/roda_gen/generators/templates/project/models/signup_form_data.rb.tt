# frozen_string_literal: true

# Memoised per Puma worker, call SignupFormData.reset! after a seed reload
module SignupFormData
  module_function

  def countries = cache[:countries]

  def languages_by_country = cache[:languages_by_country]

  def time_zones_by_country = cache[:time_zones_by_country]

  def reset! = (@cache = nil)

  def cache
    @cache ||= {
      countries:             countries_query.freeze,
      languages_by_country:  languages_by_country_query.freeze,
      time_zones_by_country: time_zones_by_country_query.freeze
    }.freeze
  end

  def countries_query
    Country.order(:name).all
  end

  def languages_by_country_query
    countries = Sequel[:countries]
    lang      = Sequel[:lang]
    cl        = Sequel[:country_languages]

    CountryLanguage
      .join(:countries, iso_code: :country)
      .join(Sequel[:languages].as(:lang), iso_code: cl[:language])
      .select(
        countries[:iso_code].as(:country_iso),
        countries[:name].as(:country_name),
        lang[:iso_code].as(:language_code),
        lang[:name].as(:language_name)
      )
      .order(countries[:name], Sequel.desc(cl[:preferred]), lang[:name])
      .all
      .group_by { |r| [r[:country_iso], r[:country_name]] }
  end

  def time_zones_by_country_query
    countries = Sequel[:countries]
    ctz       = Sequel[:country_time_zones]

    CountryTimeZone
      .join(:countries, iso_code: :country)
      .select(
        countries[:iso_code].as(:country_iso),
        countries[:name].as(:country_name),
        ctz[:time_zone]
      )
      .order(countries[:name], ctz[:time_zone])
      .all
      .group_by { |r| [r[:country_iso], r[:country_name]] }
  end
end
