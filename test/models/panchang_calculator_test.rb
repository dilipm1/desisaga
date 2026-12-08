require "test_helper"

class PanchangCalculatorTest < ActiveSupport::TestCase
  test "2026-2030 dates satisfy astronomical and tithi invariants" do
    (2026..2030).each do |year|
      shivratri   = Date.iso8601(PanchangCalculator.date_for("maha-shivratri", year))
      holi        = Date.iso8601(PanchangCalculator.date_for("holi", year))
      ugadi       = Date.iso8601(PanchangCalculator.date_for("ugadi", year))
      rama_navami = Date.iso8601(PanchangCalculator.date_for("rama-navami", year))
      raksha      = Date.iso8601(PanchangCalculator.date_for("raksha-bandhan", year))
      janmashtami = Date.iso8601(PanchangCalculator.date_for("krishna-janmashtami", year))
      ganesh      = Date.iso8601(PanchangCalculator.date_for("ganesh-chaturthi", year))
      onam        = Date.iso8601(PanchangCalculator.date_for("onam", year))
      navratri    = Date.iso8601(PanchangCalculator.date_for("navratri", year))
      dussehra    = Date.iso8601(PanchangCalculator.date_for("dussehra", year))
      diwali      = Date.iso8601(PanchangCalculator.date_for("diwali", year))
      chhath      = Date.iso8601(PanchangCalculator.date_for("chhath-puja", year))

      assert_includes 14..18, (holi - shivratri).to_i, "Shivratri->Holi delta invalid for #{year}"
      assert_includes 7..10, (janmashtami - raksha).to_i, "Raksha->Janmashtami delta invalid for #{year}"
      assert_includes 9..12, (ganesh - janmashtami).to_i, "Janmashtami->Ganesh delta invalid for #{year}"
      assert onam >= Date.new(year, 8, 17) && onam <= Date.new(year, 9, 16), "Onam outside Chingam in #{year}: #{onam}"
      assert_includes 8..10, (dussehra - navratri).to_i, "Navratri->Dussehra delta invalid for #{year}"
      assert_includes 27..30, (diwali - navratri).to_i, "Navratri->Diwali delta invalid for #{year}"
      assert_includes 5..7, (chhath - diwali).to_i, "Diwali->Chhath delta invalid for #{year}"
      assert rama_navami > ugadi, "Rama Navami must follow Ugadi in #{year}"
    end
  end

  test "all JSON variant regions align with Product::REGIONS and have default variants" do
    PanchangCalculator.festivals.each do |f|
      regions = f["variants"].map { |v| v["region"] }
      assert_includes regions, "default", "#{f['id']} missing default variant"
      regions.each do |r|
        assert_includes Product::REGIONS, r, "Unknown region #{r} in #{f['id']}"
      end
    end
  end

  test "next_festival wraps years, respects state_code, and treats empty region as default" do
    default_jan = Festivals.next_festival(from: Date.new(2026, 12, 20), region: "")
    assert_equal "Makara Sankranti", default_jan[:festival].name
    assert_equal "2027-01-15", default_jan[:festival].date

    tn = Festivals.next_festival(from: Date.new(2026, 12, 20), region: "TN")
    assert_equal "Thai Pongal", tn[:festival].name

    gj = Festivals.next_festival(from: Date.new(2026, 12, 20), region: "gujarat")
    assert_equal "Uttarayan", gj[:festival].name
  end

  test "days_left and format_date_label handle blank dates safely" do
    assert_nil Festivals.days_left("")
    assert_nil Festivals.days_left(nil)
    assert_equal "", Festivals.format_date_label("")
    assert_equal "8 Nov", Festivals.format_date_label("2026-11-08")
  end
end
