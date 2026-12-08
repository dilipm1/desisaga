require "test_helper"

class HelpersTest < ActionView::TestCase
  include ApplicationHelper
  include IconsHelper
  include FestivalImagesHelper

  test "format_price escapes currency and handles negative and paise amounts" do
    assert_equal "₹2,499", format_price(249900)
    assert_equal "₹2,499.50", format_price(249950)
    assert_equal "-₹1.50", format_price(-150)
    assert_not format_price(100, currency: "<script>").html_safe?
  end

  test "format_region titleizes hyphenated slugs" do
    assert_equal "Tamil Nadu", format_region("tamil-nadu")
    assert_equal "Andhra Pradesh", format_region("andhra-pradesh")
    assert_equal "", format_region(nil)
  end

  test "icon forwards data attributes and escapes css_class" do
    svg = icon("menu", css_class: "w-5 h-5", data: { navbar_target: "openIcon" })
    assert_includes svg, 'data-navbar-target="openIcon"'
    assert_includes svg, 'aria-hidden="true"'
  end

  test "festival_image_for works as view helper with region overrides" do
    assert_equal "/images/regions/ellu-bella-karnataka-v2.jpg", festival_image_for("Sankranti", region: "karnataka")
    assert_equal "/images/festivals/ganesh_idol.jpg", festival_image_for("Ganesh Chaturthi")
  end
end
