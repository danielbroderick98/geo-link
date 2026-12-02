class ApplicationMailer < ActionMailer::Base
  # This is the Rails default sender; admin request decisions do not send email.
  default from: "from@example.com"
  layout "mailer"
end
