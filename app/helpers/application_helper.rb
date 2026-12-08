module ApplicationHelper
  include Pagy::Frontend

  DEFAULT_CATEGORY_BADGE = "bg-amber-500/10 border-amber-400/30 text-amber-300".freeze
  CATEGORY_BADGE_CLASSES = {
    "Diwali"           => "bg-amber-500/10 border-amber-400/30 text-amber-300",
    "Puja"             => "bg-orange-500/10 border-orange-400/30 text-orange-300",
    "Wedding"          => "bg-rose-500/10 border-rose-400/30 text-rose-300",
    "Housewarming"     => "bg-emerald-500/10 border-emerald-400/30 text-emerald-300",
    "Navratri"         => "bg-purple-500/10 border-purple-400/30 text-purple-300",
    "Raksha Bandhan"   => "bg-pink-500/10 border-pink-400/30 text-pink-300",
    "Holi"             => "bg-fuchsia-500/10 border-fuchsia-400/30 text-fuchsia-300",
    "Ganesh Chaturthi" => "bg-amber-500/10 border-amber-400/30 text-amber-300",
    "Sankranti"        => "bg-yellow-500/10 border-yellow-400/30 text-yellow-300",
    "Shivratri"        => "bg-slate-500/10 border-slate-400/30 text-slate-300",
    "Ugadi"            => "bg-green-500/10 border-green-400/30 text-green-300",
    "Rama Navami"      => "bg-orange-500/10 border-orange-400/30 text-orange-300",
    "Vaisakhi"         => "bg-amber-500/10 border-amber-400/30 text-amber-300",
    "Janmashtami"      => "bg-blue-500/10 border-blue-400/30 text-blue-300",
    "Onam"             => "bg-yellow-500/10 border-yellow-400/30 text-yellow-300",
    "Dussehra"         => "bg-red-500/10 border-red-400/30 text-red-300",
    "Chhath Puja"      => "bg-orange-500/10 border-orange-400/30 text-orange-300"
  }.freeze

  # Returns a plain HTML-escaped UTF-8 string (zero .html_safe XSS risk)
  def format_price(amount_cents, currency: "INR")
    return "" if amount_cents.nil?

    sign = amount_cents.negative? ? "-" : ""
    abs = amount_cents.abs
    symbol = currency == "INR" ? "₹" : "#{currency} "
    formatted = if abs % 100 != 0
      number_with_delimiter(format("%.2f", abs / 100.0))
    else
      number_with_delimiter(abs / 100)
    end
    "#{sign}#{symbol}#{formatted}"
  end

  def format_region(region)
    return "" if region.blank?

    region.to_s.tr("-", " ").titleize
  end

  def category_badge_class(category)
    CATEGORY_BADGE_CLASSES.fetch(category, DEFAULT_CATEGORY_BADGE)
  end
end
