class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, name: "login_ip",
             with: -> { redirect_to login_path, alert: "Try again later.", status: :see_other }
  rate_limit to: 10, within: 15.minutes, only: :create, name: "login_email",
             by: -> { params[:email_address].to_s.strip.downcase },
             with: -> { redirect_to login_path, alert: "Try again later.", status: :see_other }

  def new
    redirect_to(current_user.admin? ? admin_root_path : root_path) if authenticated?
  end

  def create
    email = params[:email_address].is_a?(String) ? params[:email_address] : ""
    password = params[:password].is_a?(String) ? params[:password] : ""

    if email.present? && password.present? && (user = User.authenticate_by(email_address: email, password: password))
      start_new_session_for user
      redirect_to after_authentication_url, status: :see_other
    else
      redirect_to login_path, alert: "Try another email address or password.", status: :see_other
    end
  end

  def destroy
    terminate_session
    redirect_to login_path, status: :see_other
  end
end
