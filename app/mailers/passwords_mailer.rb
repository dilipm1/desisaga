class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    mail subject: "Reset your Desi Saga password", to: user.email_address
  end
end
