require "test_helper"

class RsvpMailerTest < ActionMailer::TestCase
  test "guest_confirmation sends Spanish confirmation with personal link" do
    invitation = invitations(:camila_and_andres)
    I18n.with_locale(:es) do
      mail = RsvpMailer.guest_confirmation(invitation)

      assert_equal "Confirmación recibida — Rossimari y Roger · 3 de julio de 2027", mail.subject
      assert_equal [ "camila@example.com" ], mail.to
      assert_equal [ "rsvp@rossiyroger.com" ], mail.from
      assert_equal [ "rsvp@rossiyroger.com" ], mail.reply_to
      assert_match "Camila Pérez", mail.text_part.body.decoded
      assert_match "Andrés Gómez", mail.html_part.body.decoded
      assert_match invitation.public_url, mail.text_part.body.decoded
      assert_match invitation.wallet_url, mail.text_part.body.decoded
      assert_match invitation.wallet_url, mail.html_part.body.decoded
      assert_match "Iglesia La Torcoroma", mail.text_part.body.decoded
    end
  end

  test "guest_confirmation sends English confirmation to attending invitation" do
    invitation = invitations(:camila_and_andres)
    I18n.with_locale(:en) do
      mail = RsvpMailer.guest_confirmation(invitation)

      assert_equal "RSVP Confirmed — Rossimari & Roger · July 3, 2027", mail.subject
      assert_equal [ "camila@example.com" ], mail.to
      assert_match "We can't wait to celebrate with you!", mail.text_part.body.decoded
      assert_match invitation.public_url, mail.text_part.body.decoded
    end
  end

  test "guest_confirmation sends declined email without schedule block" do
    invitation = invitations(:carlos_solo)
    I18n.with_locale(:es) do
      mail = RsvpMailer.guest_confirmation(invitation)

      assert_equal "Gracias por responder — Rossimari y Roger", mail.subject
      assert_equal [ "carlos@example.com" ], mail.to
      assert_match "Te vamos a extrañar", mail.text_part.body.decoded
      assert_no_match(/Iglesia La Torcoroma/, mail.text_part.body.decoded)
      assert_no_match(/#{Regexp.escape(invitation.wallet_url)}/, mail.text_part.body.decoded)
    end
  end

  test "couple_notification includes per-guest details and live per-person totals" do
    invitation = invitations(:camila_and_andres)
    I18n.with_locale(:es) do
      mail = RsvpMailer.couple_notification(invitation)

      assert_equal [ "rsvp@rossiyroger.com" ], mail.to
      assert_equal [ "camila@example.com" ], mail.reply_to
      assert_match "Camila y Andrés (2 / 2 confirmados)", mail.subject
      assert_match "Camila Pérez", mail.text_part.body.decoded
      assert_match "Sin mariscos", mail.text_part.body.decoded
      assert_match "2 confirmados · 1 no asisten · 2 pendientes (5 invitados totales)", mail.text_part.body.decoded
    end
  end
end
