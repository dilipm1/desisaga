module Festivals
  Festival = Struct.new(:id, :name, :date, :ritual, :items, :category, :variant, :base_id, keyword_init: true)

  # Legacy static list (kept as fallback if JSON table is exhausted/unavailable)
  LEGACY_DATED = [
    Festival.new(
      id: "raksha-bandhan",
      name: "Raksha Bandhan",
      date: "2026-08-28",
      ritual: "The rakhi you tie for a sibling",
      items: [ "rakhi", "roli-chawal", "sweets", "a card in your words" ],
      category: "Raksha Bandhan"
    ),
    Festival.new(
      id: "ganesh-chaturthi",
      name: "Ganesh Chaturthi",
      date: "2026-09-14",
      ritual: "Welcoming Bappa home",
      items: [ "eco idol", "modak", "durva grass", "aarti book" ],
      category: "Ganesh Chaturthi"
    ),
    Festival.new(
      id: "navratri",
      name: "Navratri",
      date: "2026-10-11",
      ritual: "Nine nights of the goddess",
      items: [ "dandiya", "chunri", "puja samagri", "Durga idol" ],
      category: "Navratri"
    ),
    Festival.new(
      id: "diwali",
      name: "Diwali",
      date: "2026-11-08",
      ritual: "The festival of lights",
      items: [ "clay diyas", "rangoli", "sweets box", "aarti thali" ],
      category: "Diwali"
    ),
    Festival.new(
      id: "holi",
      name: "Holi",
      date: "2027-03-22",
      ritual: "The festival of colours",
      items: [ "organic gulaal", "gujiya", "thandai mix" ],
      category: "Holi"
    )
  ].freeze

  DATED_FESTIVALS = LEGACY_DATED

  ANYTIME_RITUALS = [
    Festival.new(
      id: "wedding",
      name: "Wedding",
      date: "",
      ritual: "A shagun for the couple",
      items: [ "mangalsutra", "sindoor", "shagun envelope" ],
      category: "Wedding"
    ),
    Festival.new(
      id: "housewarming",
      name: "Housewarming",
      date: "",
      ritual: "Aashirwad for the new home",
      items: [ "Ganesh idol", "kalash", "coconut", "toran" ],
      category: "Housewarming"
    ),
    Festival.new(
      id: "puja",
      name: "Puja",
      date: "",
      ritual: "A thali for everyday worship",
      items: [ "brass thali", "camphor", "kumkum", "puja guide" ],
      category: "Puja"
    )
  ].freeze

  module_function

  def build_dated_for(year, region: nil)
    norm_region = region.presence
    PanchangCalculator.all_for_year(year, region: norm_region).map do |h|
      variant = PanchangCalculator.select_variant(h, region: norm_region)
      Festival.new(
        id: h["id"],
        name: variant&.[]("alias") || h["base_name"],
        date: h["date"],
        ritual: variant&.[]("ritual") || h["base_name"],
        items: variant&.[]("items") || [],
        category: h["category"],
        variant: variant,
        base_id: h["id"]
      )
    end
  end

  def dated_festivals(region: nil, from: Date.current)
    from_date = from.to_date
    [ from_date.year, from_date.year + 1 ]
      .flat_map { |y| build_dated_for(y, region: region) }
      .select { |f| f.date.present? }
      .sort_by(&:date)
  end

  def dated(region: nil, from: Date.current)
    dated_festivals(region: region, from: from)
  end

  def dated_for_year(year, region: nil)
    build_dated_for(year, region: region)
  end

  def days_left(date, from: Date.current)
    return nil if date.blank?

    (Date.iso8601(date.to_s) - from.to_date).to_i
  rescue Date::Error
    nil
  end

  def format_date_label(date)
    return "" if date.blank?

    Date.iso8601(date.to_s).strftime("%-d %b")
  rescue Date::Error
    ""
  end

  def next_festival(from: Date.current, region: nil)
    result = PanchangCalculator.next_festival(from: from, region: region)
    return result if result

    from_date = from.to_date
    DATED_FESTIVALS.each do |festival|
      remaining = days_left(festival.date, from: from_date)
      if remaining && remaining >= 0
        return { festival: festival, days_left: remaining, region: region.presence, base_id: festival.id }
      end
    end
    nil
  end
end
