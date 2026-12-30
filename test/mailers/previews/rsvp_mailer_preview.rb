class RsvpMailerPreview < ActionMailer::Preview
  def guest_confirmation_accepted_es
    I18n.with_locale(:es) do
      RsvpMailer.guest_confirmation(sample_attending_rsvp).message
    end
  end

  def guest_confirmation_accepted_en
    I18n.with_locale(:en) do
      RsvpMailer.guest_confirmation(sample_attending_rsvp).message
    end
  end

  def guest_confirmation_declined_es
    I18n.with_locale(:es) do
      RsvpMailer.guest_confirmation(sample_declined_rsvp).message
    end
  end

  def couple_notification
    I18n.with_locale(:es) do
      RsvpMailer.couple_notification(sample_attending_rsvp).message
    end
  end

  private

  def sample_attending_rsvp
    Rsvp.new(
      guest_name: "Camila y Andrés",
      email: "camila@example.com",
      attending: true,
      dietary_notes: "Sin mariscos",
      song_request: "La Rebelión — Joe Arroyo"
    )
  end

  def sample_declined_rsvp
    Rsvp.new(
      guest_name: "Carlos Mendoza",
      email: "carlos@example.com",
      attending: false
    )
  end
end
