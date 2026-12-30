class RsvpMailerPreview < ActionMailer::Preview
  def guest_confirmation_accepted_es
    I18n.with_locale(:es) do
      RsvpMailer.guest_confirmation(sample_attending_invitation).message
    end
  end

  def guest_confirmation_accepted_en
    I18n.with_locale(:en) do
      RsvpMailer.guest_confirmation(sample_attending_invitation).message
    end
  end

  def guest_confirmation_declined_es
    I18n.with_locale(:es) do
      RsvpMailer.guest_confirmation(sample_declined_invitation).message
    end
  end

  def couple_notification
    I18n.with_locale(:es) do
      RsvpMailer.couple_notification(sample_attending_invitation).message
    end
  end

  private

  def sample_attending_invitation
    inv = Invitation.new(
      label: "Camila y Andrés",
      token: "preview-token-1234",
      email: "camila@example.com",
      locale: "es",
      song_request: "La Rebelión — Joe Arroyo"
    )
    inv.guests.build(full_name: "Camila Pérez", attending: true, dietary_notes: "Sin mariscos")
    inv.guests.build(full_name: "Andrés Gómez", attending: true)
    inv
  end

  def sample_declined_invitation
    inv = Invitation.new(
      label: "Carlos Mendoza",
      token: "preview-token-5678",
      email: "carlos@example.com",
      locale: "es"
    )
    inv.guests.build(full_name: "Carlos Mendoza", attending: false)
    inv
  end
end
