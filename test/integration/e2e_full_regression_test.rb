require "test_helper"

class E2EFullRegressionTest < ActionDispatch::IntegrationTest
  setup do
    @browser_headers = { "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/120.0.0.0 Safari/537.36" }
    @product = products(:diwali_hamper)
    @admin = users(:one)
  end

  test "full end-to-end user and admin regression flow with ahoy and blazer" do
    # 1. Health check
    get "/up"
    assert_response :success

    # 2. Storefront Navigation
    get "/", headers: @browser_headers
    assert_response :success
    assert_select "h1"

    get "/products", headers: @browser_headers
    assert_response :success

    get "/products", params: { category: "Diwali" }, headers: @browser_headers
    assert_response :success

    get "/products", params: { region: "tamil-nadu" }, headers: @browser_headers
    assert_response :success
    assert_select "h3", "Thai Pongal Harvest Hamper"

    assert_difference -> { Ahoy::Event.where(name: "product_viewed").count }, 1 do
      get "/products/#{@product.slug}", headers: @browser_headers
      assert_response :success
    end

    # 3. Add to Cart & Checkout Events
    assert_difference -> { Ahoy::Event.where(name: "add_to_cart").count }, 1 do
      post "/cart_items", params: { product_id: @product.id }, headers: @browser_headers
      assert_response :redirect
    end

    get "/cart", headers: @browser_headers
    assert_response :success

    assert_difference -> { Ahoy::Event.where(name: "checkout_started").count }, 1 do
      get "/checkout", headers: @browser_headers
      assert_response :success
    end

    assert_difference -> { Ahoy::Event.where(name: "order_placed").count }, 1 do
      post "/checkout", headers: @browser_headers
      assert_redirected_to checkout_success_path
    end

    follow_redirect!
    assert_response :success
    assert_select "h1", /Shubh Labh/

    # 4. Security & Access Control for Anonymous / Unauthenticated
    get "/admin/products"
    assert_redirected_to login_path

    get "/admin/blazer"
    assert_redirected_to "/login"

    # 5. Admin Authentication
    sign_in_as(@admin)

    # 6. Admin Panel CRUD view
    get "/admin/products"
    assert_response :success
    assert_select "h1", /Inventory/i

    get "/admin/products/new"
    assert_response :success

    # 7. Blazer Analytics Dashboard + Read-Only Enforcement
    get "/admin/blazer"
    assert_response :success

    read_res = Blazer.data_sources["main"].run_statement("SELECT COUNT(*) AS cnt FROM products")
    assert_nil read_res.error, "Blazer read query failed: #{read_res.error}"
    assert read_res.rows.is_a?(Array)

    write_res = Blazer.data_sources["main"].run_statement("DELETE FROM products")
    assert write_res.error.present?, "Expected Blazer read-only connection to reject DELETE"

    # 8. Sign Out
    sign_out
    get "/admin/products"
    assert_redirected_to login_path

    get "/admin/blazer"
    assert_redirected_to "/login"

    # 9. Panchang Engine (pinned date for determinism)
    fest = Festivals.next_festival(from: Date.new(2026, 9, 1))
    assert fest.present?
    assert_equal "Krishna Janmashtami", fest[:festival].name
  end
end
