require "test_helper"

class SecurityAndRoutingTest < ActionDispatch::IntegrationTest
  test "removed basecamp capture endpoint returns 404 and does not redirect to login" do
    get "/basecamp/capture"
    assert_response :not_found
  end

  test "unknown HTML and non-HTML paths return 404 without redirecting to login" do
    get "/this-route-does-not-exist"
    assert_response :not_found

    get "/wp-login.php"
    assert_response :not_found

    get "/missing.json"
    assert_response :not_found
  end

  test "www subdomain 301 redirects to apex preserving path and query string" do
    host! "www.desisaga.com"
    get "/products?category=Diwali&utm_source=test"
    assert_response :moved_permanently
    assert_equal "https://desisaga.com/products?category=Diwali&utm_source=test", response.location
  end

  test "navbar links cart icon to /cart and renders Stimulus mobile targets" do
    get root_path
    assert_response :success
    assert_select "nav a[href='/cart']"
    assert_select "nav svg[data-navbar-target='openIcon']"
    assert_select "nav svg[data-navbar-target='closeIcon']"
  end

  test "ahoy excludes login and crawl-trap visits" do
    headers = { "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120.0.0.0" }
    assert_no_difference "Ahoy::Visit.count" do
      get login_path, headers: headers
    end
  end
end
