require "test_helper"

class ProductsControllerTest < ActionDispatch::IntegrationTest
  test "index supports search, sort, category, and region filters" do
    get products_path, params: { q: "camphor" }
    assert_response :success
    assert_select "h3", "Complete Puja Kit"

    get products_path, params: { sort: "price.desc" }
    assert_response :success

    get products_path, params: { category: "Sankranti", region: "tamil-nadu" }
    assert_response :success
    assert_select "h3", "Thai Pongal Harvest Hamper"
  end

  test "index ignores unvalidated category to prevent heading spoofing" do
    get products_path, params: { category: "Injected Heading" }
    assert_response :success
    assert_select "h1", "All Hampers"
  end

  test "index terminates Meta ®ion= crawl trap with 301 redirect" do
    get "/products?category=Onam%C2%AEion=odisha%C2%AEion=bihar"
    assert_redirected_to products_path
    assert_response :moved_permanently
  end

  test "index rescues invalid and overflow page numbers without 500" do
    get products_path, params: { page: "abc" }
    assert_response :success

    get products_path, params: { page: 0 }
    assert_response :success

    get products_path, params: { page: 999, category: "Diwali" }
    assert_response :success
    assert_select "h1", "Diwali"
  end

  test "show returns 404 for unknown slug on HTML and JSON" do
    get product_path("no-such-hamper")
    assert_response :not_found

    get "/products/no-such-hamper.json"
    assert_response :not_found
  end
end
