class ProductRecordable < ApplicationRecord
  has_many :recordings, as: :recordable, dependent: :restrict_with_exception

  validates :name, :slug, :category, presence: true
  validates :price, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :category, inclusion: { in: Product::CATEGORIES }
  validates :region, inclusion: { in: Product::DISPLAY_REGIONS }, allow_blank: true
end
