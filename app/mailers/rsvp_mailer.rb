class RsvpMailer < ApplicationMailer
  def guest_confirmation(rsvp)
    @rsvp = rsvp
    subject_key = rsvp.attending? ? "wedding.mailer.guest_confirmation.accepted_subject" : "wedding.mailer.guest_confirmation.declined_subject"

    mail(
      to: rsvp.email,
      subject: I18n.t(subject_key)
    )
  end

  def couple_notification(rsvp)
    @rsvp = rsvp
    @attending_count = Rsvp.attending.count
    @declined_count = Rsvp.declined.count
    @total_count = Rsvp.count

    recipient = ENV.fetch("RSVP_NOTIFICATION_EMAIL", "rsvp@rossiyroger.com")
    status_label = I18n.t(rsvp.attending? ? "wedding.rsvp.attendance_yes" : "wedding.rsvp.attendance_no")

    mail(
      to: recipient,
      reply_to: rsvp.email,
      subject: I18n.t("wedding.mailer.couple_notification.subject", name: rsvp.guest_name, status: status_label)
    )
  end
end
