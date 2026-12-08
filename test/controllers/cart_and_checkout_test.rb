require "test_helper"

class CartAndCheckoutTest < ActionDispatch::IntegrationTest
  test "add, increment, clamp, remove, and clear cart" do
    hamper = products(:diwali_hamper)

    post cart_items_path, params: { product_id: hamper.id }
    assert_response :redirect

    patch cart_item_path(hamper.id), params: { quantity: 150 }
    assert_redirected_to cart_path
    assert_equal 99, session[:cart][hamper.id.to_s]

    patch cart_item_path(hamper.id), params: { quantity: 0 }
    assert_redirected_to cart_path
    assert_nil session[:cart][hamper.id.to_s]

    post cart_items_path, params: { product_id: hamper.id }
    delete cart_path
    assert_redirected_to cart_path
    assert_nil session[:cart]
  end

  test "rejects out-of-stock product and arbitrary cart key injection" do
    sold_out = products(:out_of_stock_hamper)
    post cart_items_path, params: { product_id: sold_out.id }
    assert_redirected_to product_path(sold_out)
    assert_empty session[:cart] || {}

    patch cart_item_path("9999999"), params: { quantity: 5 }
    assert_redirected_to cart_path
    assert_nil session[:cart]&.[]("9999999")
  end

  test "checkout requires non-empty cart and gates success page with one-time flash" do
    get checkout_path
    assert_redirected_to products_path

    get checkout_success_path
    assert_redirected_to products_path

    post cart_items_path, params: { product_id: products(:diwali_hamper).id }
    post checkout_path
    assert_redirected_to checkout_success_path
    assert_nil session[:cart]

    follow_redirect!
    assert_response :success
    assert_select "h1", /Shubh Labh/
  end
end
