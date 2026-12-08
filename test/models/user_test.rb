require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal "downcased@example.com", user.email_address
  end

  test "validates email presence, format, uniqueness, and 12-char password" do
    bad = User.new(email_address: "not-an-email", password: "short", role: "customer")
    assert_not bad.valid?
    assert bad.errors[:email_address].any?
    assert bad.errors[:password].any?

    dup = User.new(email_address: users(:one).email_address, password: "a-very-strong-password", role: "customer")
    assert_not dup.valid?
    assert dup.errors[:email_address].any?
  end

  test "admin? checks role column only and does not bypass via email" do
    assert users(:one).admin?
    assert_not users(:two).admin?

    demoted = User.new(email_address: ENV.fetch("ADMIN_EMAIL", "admin@desisaga.com"), role: "customer")
    assert_not demoted.admin?
  end

  test "display_name falls back to email_address" do
    user = User.new(email_address: "shopper@example.com")
    assert_equal "shopper@example.com", user.display_name
    user.name = "Asha"
    assert_equal "Asha", user.display_name
  end
end
