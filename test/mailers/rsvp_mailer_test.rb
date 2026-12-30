require "test_helper"

class RsvpMailerTest < ActionMailer::TestCase
  test "guest_confirmation sends Spanish confirmation to attending guest" do
    rsvp = rsvps(:attending_guest)
    I18n.with_locale(:es) do
      mail = RsvpMailer.guest_confirmation(rsvp)

      assert_equal "Confirmación recibida — Rossimari y Roger · 3 de julio de 2027", mail.subject
      assert_equal [ "camila@example.com" ], mail.to
      assert_equal [ "rsvp@rossiyroger.com" ], mail.from
      assert_equal [ "rsvp@rossiyroger.com" ], mail.reply_to
      assert_match "Camila y Andrés", mail.text_part.body.decoded
      assert_match "Camila y Andrés", mail.html_part.body.decoded
      assert_match "Iglesia La Torcoroma", mail.text_part.body.decoded
      assert_match "Hotel Country International", mail.html_part.body.decoded
    end
  end

  test "guest_confirmation sends English confirmation to attending guest" do
    rsvp = rsvps(:attending_guest)
    I18n.with_locale(:en) do
      mail = RsvpMailer.guest_confirmation(rsvp)

      assert_equal "RSVP Confirmed — Rossimari & Roger · July 3, 2027", mail.subject
      assert_equal [ "camila@example.com" ], mail.to
      assert_match "We can't wait to celebrate with you!", mail.text_part.body.decoded
      assert_match "https://rossiyroger.com/en", mail.text_part.body.decoded
    end
  end

  test "guest_confirmation sends gentle declined email without schedule block" do
    rsvp = rsvps(:declined_guest)
    I18n.with_locale(:es) do
      mail = RsvpMailer.guest_confirmation(rsvp)

      assert_equal "Gracias por responder — Rossimari y Roger", mail.subject
      assert_equal [ "carlos@example.com" ], mail.to
      assert_match "Te vamos a extrañar", mail.text_part.body.decoded
      assert_no_match(/Iglesia La Torcoroma/, mail.text_part.body.decoded)
    end
  end

  test "couple_notification sends summary with guest email as reply_to" do
    rsvp = rsvps(:attending_guest)
    I18n.with_locale(:es) do
      mail = RsvpMailer.couple_notification(rsvp)

      assert_equal [ "rsvp@rossiyroger.com" ], mail.to
      assert_equal [ "camila@example.com" ], mail.reply_to
      assert_match "Camila y Andrés", mail.subject
      assert_match "Sin mariscos", mail.text_part.body.decoded
      assert_match "La Rebelión", mail.text_part.body.decoded
    end
  end
end
