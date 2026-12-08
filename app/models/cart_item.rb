class CartItem
  include ActiveModel::Model
  include ActiveModel::Attributes

  MAX_QUANTITY = 99

  attribute :product
  attribute :quantity, :integer, default: 1

  delegate :id, :name, :slug, :price, :currency, :category, :primary_image, :in_stock?, to: :product, allow_nil: true

  validates :product, presence: true
  validates :quantity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: MAX_QUANTITY }

  def line_total
    (price || 0) * quantity.to_i
  end
end
