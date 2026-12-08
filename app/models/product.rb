class Product < ApplicationRecord
  CATEGORIES = [
    "Diwali",
    "Puja",
    "Wedding",
    "Housewarming",
    "Navratri",
    "Raksha Bandhan",
    "Holi",
    "Ganesh Chaturthi",
    "Sankranti",
    "Shivratri",
    "Ugadi",
    "Rama Navami",
    "Vaisakhi",
    "Janmashtami",
    "Onam",
    "Dussehra",
    "Chhath Puja"
  ].freeze

  REGIONS = %w[
    tamil-nadu gujarat punjab karnataka maharashtra kerala
    andhra-pradesh telangana west-bengal bihar assam odisha uttar-pradesh default
  ].freeze

  DISPLAY_REGIONS = (REGIONS - %w[ default ]).freeze
  CURRENCIES = %w[ INR ].freeze
  FALLBACK_IMAGE = "https://images.pexels.com/photos/1303092/pexels-photo-1303092.jpeg?auto=compress&cs=tinysrgb&w=800".freeze
  SAFE_IMAGE_URL_REGEX = /\A(\/[^\s]*|https?:\/\/[^\s]+)\z/i
  ARRAY_COLUMNS = %i[ images tags ritual_contents ].freeze
  private_constant :ARRAY_COLUMNS

  normalizes :region, with: ->(r) {
    val = r.to_s.strip.downcase
    val.blank? || val == "default" ? nil : val
  }

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true,
    format: { with: /\A[a-z0-9-]+\z/, message: "must be lowercase letters, numbers, and dashes" }
  validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :category, inclusion: { in: CATEGORIES }
  validates :region, inclusion: { in: DISPLAY_REGIONS }, allow_nil: true
  validates :currency, inclusion: { in: CURRENCIES }
  validates :in_stock, :featured, inclusion: { in: [ true, false ] }
  validate :price_in_rupees_format
  validate :images_urls_safe

  before_validation :normalize_slug
  before_validation :coerce_array_columns
  before_validation :set_defaults

  scope :featured, -> { where(featured: true) }
  scope :in_category, ->(category) { where(category: category) }
  scope :in_region, ->(region) { where(region: region) if region.present? }
  scope :search, ->(query) {
    cleaned = query.to_s.strip.downcase
    next all if cleaned.blank?

    escaped = ActiveRecord::Base.sanitize_sql_like(cleaned)
    q = "%#{escaped}%"
    where(
      "lower(name) LIKE :q ESCAPE '\\' OR lower(description) LIKE :q ESCAPE '\\' OR lower(tags) LIKE :q ESCAPE '\\' OR lower(ritual_contents) LIKE :q ESCAPE '\\'",
      q: q
    )
  }

  def self.find_by_slug!(slug)
    find_by!(slug: slug.to_s)
  end

  def primary_image
    img = images.is_a?(Array) ? images.first : nil
    return img if img.present?

    FestivalImagesHelper.image_for(category, region: region) || FALLBACK_IMAGE
  end

  def to_param
    slug_in_database.presence || slug
  end

  # Virtual attribute for admin form (rupees with optional paise, e.g. "2499" or "2499.50")
  def price_in_rupees
    return @price_in_rupees_input if defined?(@price_in_rupees_input)
    return nil if price.nil?

    price % 100 == 0 ? (price / 100).to_s : format("%.2f", price / 100.0)
  end

  def price_in_rupees=(val)
    @price_in_rupees_input = val
    @price_in_rupees_invalid = false
    if val.blank?
      self.price = nil
      return
    end

    cleaned = val.to_s.strip.delete(",")
    self.price = (BigDecimal(cleaned) * 100).round
  rescue ArgumentError
    @price_in_rupees_invalid = true
    self.price = nil
  end

  private
    def normalize_slug
      if slug.blank? && name.present?
        self.slug = name.to_s.parameterize
      elsif slug.present?
        self.slug = slug.to_s.strip.downcase
      end
    end

    def coerce_array_columns
      ARRAY_COLUMNS.each do |col|
        value = public_send(col)
        next if value.nil?

        coerced = value.is_a?(Array) ? value.map { |v| v.to_s.strip }.reject(&:blank?) : split_array_string(value)
        public_send("#{col}=", coerced)
      end
    end

    def split_array_string(value)
      value.to_s.split(/[\r\n,]+/).map(&:strip).reject(&:blank?)
    end

    def set_defaults
      self.currency = "INR" if currency.blank?
      self.in_stock = true if in_stock.nil?
      self.featured = false if featured.nil?
    end

    def price_in_rupees_format
      errors.add(:price_in_rupees, "must be a valid number") if @price_in_rupees_invalid
    end

    def images_urls_safe
      return unless images.is_a?(Array)

      images.each do |url|
        unless url.to_s.match?(SAFE_IMAGE_URL_REGEX)
          errors.add(:images, "contains an invalid image URL: #{url}")
        end
      end
    end
end
