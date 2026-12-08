class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "Desi Saga <no-reply@desisaga.com>")
  layout "mailer"
end
