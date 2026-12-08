class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: %i[ create edit update ], name: "pw_ip",
             with: -> { redirect_to new_password_path, alert: "Try again later.", status: :see_other }
  rate_limit to: 3, within: 15.minutes, only: :create, name: "pw_email",
             by: -> { params[:email_address].to_s.strip.downcase },
             with: -> { redirect_to login_path, notice: "Password reset instructions sent (if user with that email address exists).", status: :see_other }

  def new
  end

  def create
    email = params[:email_address].is_a?(String) ? params[:email_address] : ""
    if email.present? && (user = User.find_by(email_address: email))
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to login_path, notice: "Password reset instructions sent (if user with that email address exists).", status: :see_other
  end

  def edit
  end

  def update
    pw = params[:password].is_a?(String) ? params[:password] : ""
    pw_conf = params[:password_confirmation].is_a?(String) ? params[:password_confirmation] : ""

    if pw.blank?
      redirect_to edit_password_path(params[:token]), alert: "Password can't be blank.", status: :see_other
      return
    end

    if @user.update(password: pw, password_confirmation: pw_conf)
      @user.sessions.destroy_all
      redirect_to login_path, notice: "Password has been reset.", status: :see_other
    else
      redirect_to edit_password_path(params[:token]), alert: @user.errors.full_messages.to_sentence, status: :see_other
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token].to_s)
    rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
      redirect_to new_password_path, alert: "Password reset link is invalid or has expired.", status: :see_other
    end
end
