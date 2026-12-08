require "test_helper"

class AdminProductsControllerTest < ActionDispatch::IntegrationTest
  test "non-admin authenticated customer is blocked from admin products and blazer" do
    sign_in_as(users(:two))

    get admin_products_path
    assert_redirected_to root_path

    get "/admin/blazer"
    assert_redirected_to "/"
  end

  test "admin full CRUD with no-store cache header and safe validation errors" do
    sign_in_as(users(:one))

    get admin_products_path
    assert_response :success
    assert_equal "no-store", response.headers["Cache-Control"]

    assert_difference "Product.count", 1 do
      post admin_products_path, params: {
        product: {
          name: "New Test Hamper",
          description: "Festive test",
          price_in_rupees: "1499.50",
          category: "Diwali",
          region: "gujarat",
          in_stock: true,
          featured: false,
          images: "/images/regions/uttarayan-kite-hamper.jpg",
          tags: "test, diwali",
          ritual_contents: "diya, sweets"
        }
      }
    end
    assert_redirected_to admin_products_path
    created = Product.find_by!(slug: "new-test-hamper")
    assert_equal 149950, created.price

    # Invalid price_in_rupees renders 422 instead of 500
    patch admin_product_path(created), params: { product: { price_in_rupees: "invalid" } }
    assert_response :unprocessable_content

    patch admin_product_path(created), params: { product: { price_in_rupees: "1999" } }
    assert_redirected_to admin_products_path
    assert_equal 199900, created.reload.price

    assert_difference "Product.count", -1 do
      delete admin_product_path(created)
    end
    assert_redirected_to admin_products_path
  end
end
