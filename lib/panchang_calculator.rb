# PanchangCalculator — Option B: pre-computed table (Lahiri) + Meeus scaffolding
# Own logic: generated JSON for 2026-2030 cross-checked against Drik Panchang
require "json"
require "date"

module PanchangCalculator
  TABLE_PATH = File.expand_path("../data/festivals_generated_2026_2030.json", __dir__).freeze
  AYANAMSA_DEFAULT = "Lahiri"

  class << self
    def table
      @table ||= deep_freeze(JSON.parse(File.read(TABLE_PATH)))
    rescue StandardError => e
      Rails.logger&.warn("[PanchangCalculator] failed to load table: #{e.message}") if defined?(Rails)
      { "festivals" => [] }.freeze
    end

    def reset!
      @table = nil
      @festivals_by_id = nil
    end

    def festivals
      table["festivals"] || []
    end

    def festivals_by_id
      @festivals_by_id ||= festivals.index_by { |f| f["id"] }.freeze
    end

    def find_base(id)
      festivals_by_id[id.to_s]
    end

    def date_for(base_id, year)
      find_base(base_id)&.dig("dates", year.to_s)
    end

    def transit_for(base_id, year)
      find_base(base_id)&.dig("transits", year.to_s)
    end

    def variants_for(base_id)
      find_base(base_id)&.[]("variants") || []
    end

    def select_variant(base, region: nil)
      variants = base["variants"] || []
      return nil if variants.empty?

      if region.present?
        r = region.to_s.strip.downcase
        variants.find { |v| v["region"] == r || v["state_code"]&.casecmp?(r) } ||
          variants.find { |v| v["region"] == "default" } ||
          variants.first
      else
        variants.find { |v| v["region"] == "default" } || variants.first
      end
    end

    def observation_date(base_id, year, region: nil)
      base = find_base(base_id)
      return nil unless base

      observation_date_for(base, year, region: region)
    end

    def observation_date_for(base, year, region: nil)
      year_key = year.to_s
      if region.present?
        variant = select_variant(base, region: region)
        override = variant&.dig("observation_date_override", year_key)
        return override if override.present?
      end
      base.dig("dates", year_key)
    end

    # All dated observations for a given Gregorian year (used for calendar)
    def all_for_year(year, region: nil)
      year_key = year.to_s
      festivals.filter_map do |f|
        date = observation_date_for(f, year, region: region)
        next if date.blank?

        {
          "id" => f["id"],
          "base_name" => f["base_name"],
          "category" => f["category"],
          "type" => f["type"],
          "date" => date,
          "transit" => f.dig("transits", year_key),
          "variants" => f["variants"] || []
        }
      end.sort_by { |h| h["date"] }
    end

    # Cross-year countdown lookup (wraps Dec -> next year)
    def next_festival(from: Date.current, region: nil)
      from_date = from.to_date
      norm_region = region.presence
      years = [ from_date.year, from_date.year + 1 ]

      candidates = years.flat_map do |y|
        festivals.filter_map do |base|
          date_str = observation_date_for(base, y, region: norm_region)
          next if date_str.blank?

          date = Date.iso8601(date_str)
          next if date < from_date

          { base: base, date: date, date_str: date_str }
        rescue Date::Error
          nil
        end
      end

      earliest = candidates.min_by { |c| c[:date] }
      return nil unless earliest

      base = earliest[:base]
      variant = select_variant(base, region: norm_region)
      festival_struct = Festivals::Festival.new(
        id: base["id"],
        name: variant&.[]("alias") || base["base_name"],
        date: earliest[:date_str],
        ritual: variant&.[]("ritual") || base["base_name"],
        items: variant&.[]("items") || [],
        category: base["category"],
        variant: variant,
        base_id: base["id"]
      )

      {
        festival: festival_struct,
        days_left: (earliest[:date] - from_date).to_i,
        region: norm_region,
        base_id: base["id"]
      }
    end

    def verify_against_table(base_id, year, expected_date)
      date_for(base_id, year) == expected_date
    end

    # --- Meeus scaffolding (future live compute) ---
    def solar_longitude(_jd, ayanamsa: AYANAMSA_DEFAULT)
      nil
    end

    def tithi_at_sunrise(_date, ayanamsa: AYANAMSA_DEFAULT)
      nil
    end

    def sankranti_observation(year, sankranti_name)
      date_for(sankranti_name, year)
    end

    private
      def deep_freeze(obj)
        case obj
        when Hash
          obj.each { |k, v| deep_freeze(k); deep_freeze(v) }.freeze
        when Array
          obj.each { |v| deep_freeze(v) }.freeze
        else
          obj.freeze
        end
      end
  end
end
