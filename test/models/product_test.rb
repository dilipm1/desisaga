require "test_helper"

class ProductTest < ActiveSupport::TestCase
  test "validates required attributes and generates slug via parameterize" do
    product = Product.new(name: "Special Pūjā Box!", price: 150000, category: "Puja")
    assert product.valid?, product.errors.full_messages.inspect
    assert_equal "special-puja-box", product.slug
    assert_equal "INR", product.currency
    assert_equal true, product.in_stock
    assert_equal false, product.featured
  end

  test "normalizes blank and default region to nil" do
    p1 = Product.new(name: "Box 1", price: 100, category: "Diwali", region: "default")
    p2 = Product.new(name: "Box 2", price: 100, category: "Diwali", region: "  ")
    assert_nil p1.region
    assert_nil p2.region
  end

  test "price_in_rupees handles decimals, commas, rounding, blank, and invalid input safely" do
    product = Product.new(name: "Price Test", category: "Diwali")

    product.price_in_rupees = "2,499.50"
    assert_equal 249950, product.price
    assert product.valid?

    product.price_in_rupees = "19.999"
    assert_equal 2000, product.price

    product.price_in_rupees = "not-a-number"
    assert_not product.valid?
    assert_includes product.errors[:price_in_rupees], "must be a valid number"

    product.price_in_rupees = ""
    assert_nil product.price
    assert_not product.valid?
  end

  test "rejects unsafe image URL schemes" do
    product = Product.new(name: "Bad Image", price: 1000, category: "Diwali", images: [ "javascript:alert(1)" ])
    assert_not product.valid?
    assert product.errors[:images].any?
  end

  test "to_param uses persisted slug when dirty slug is invalid" do
    product = products(:diwali_hamper)
    product.slug = "INVALID SLUG"
    assert_equal "diwali-delight-hamper", product.to_param
  end

  test "primary_image falls back to memoized region-aware FestivalImagesHelper" do
    product = Product.new(name: "No Img", price: 1000, category: "Sankranti", region: "karnataka", images: [])
    assert_equal "/images/regions/ellu-bella-karnataka-v2.jpg", product.primary_image
  end

  test "search trims whitespace, escapes SQL LIKE wildcards, and searches ritual_contents" do
    assert_includes Product.search("  camphor  "), products(:puja_kit)
    assert_empty Product.search("100%")
    assert_equal Product.count, Product.search("   ").count
  end
end
