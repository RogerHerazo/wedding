class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAILER_FROM_ADDRESS", "Rossimari & Roger <rsvp@rossiyroger.com>") },
          reply_to: "rsvp@rossiyroger.com"
  layout "mailer"
end
