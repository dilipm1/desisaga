require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = users(:one) }

  test "new" do
    get new_password_path
    assert_response :success
  end

  test "create" do
    post passwords_path, params: { email_address: @user.email_address }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to login_path

    follow_redirect!
    assert_flash "reset instructions sent"
  end

  test "create for an unknown user redirects but sends no mail" do
    post passwords_path, params: { email_address: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to login_path

    follow_redirect!
    assert_flash "reset instructions sent"
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_flash "reset link is invalid"
  end

  test "update with strong password resets password and destroys sessions" do
    @user.sessions.create!
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: {
        password: "new-strong-password-2026",
        password_confirmation: "new-strong-password-2026"
      }
      assert_redirected_to login_path
    end
    assert_equal 0, @user.sessions.count

    follow_redirect!
    assert_flash "Password has been reset"
  end

  test "update rejects blank password" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "", password_confirmation: "" }
      assert_redirected_to edit_password_path(token)
    end
  end

  test "update rejects too-short password" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "short", password_confirmation: "short" }
      assert_redirected_to edit_password_path(token)
    end
  end

  test "update with non matching passwords" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: {
        password: "strong-password-one",
        password_confirmation: "strong-password-two"
      }
      assert_redirected_to edit_password_path(token)
    end
  end

  private
    def assert_flash(text)
      assert_select "div[role='status'], div[role='alert']", /#{Regexp.escape(text)}/
    end
end
