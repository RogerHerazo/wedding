class RsvpMailer < ApplicationMailer
  def guest_confirmation(invitation)
    @invitation = invitation
    subject_key = invitation.any_attending? ? "wedding.mailer.guest_confirmation.accepted_subject" : "wedding.mailer.guest_confirmation.declined_subject"

    mail(
      to: invitation.email,
      subject: I18n.t(subject_key)
    )
  end

  def couple_notification(invitation)
    @invitation = invitation
    @attending_count = Guest.attending.count
    @declined_count = Guest.declined.count
    @pending_count = Guest.pending.count
    @total_count = Guest.count

    recipient = ENV.fetch("RSVP_NOTIFICATION_EMAIL", "rsvp@rossiyroger.com")

    mail(
      to: recipient,
      reply_to: invitation.email.presence || recipient,
      subject: I18n.t(
        "wedding.mailer.couple_notification.subject",
        name: invitation.label,
        seats: invitation.seats_summary
      )
    )
  end
end
