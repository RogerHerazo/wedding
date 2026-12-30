require "test_helper"
require "uri"
require "cgi"

class RsvpsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "creates attending RSVP in Spanish, sends 2 emails, and keeps WhatsApp disabled by default" do
    assert_difference("Rsvp.count", 1) do
      assert_emails 2 do
        post rsvps_url,
             params: {
               rsvp: {
                 guest_name: "Camila y Andrés",
                 email: "camila@example.com",
                 attending: true,
                 dietary_notes: "Sin mariscos",
                 song_request: "La Rebelión"
               }
             },
             as: :json
      end
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal true, body["attending"]
    assert_equal "Gracias, Camila y Andrés. ¡Qué alegría celebrar contigo en Barranquilla!", body["message"]
    assert_nil body["whatsapp_url"]
  end

  test "creates attending RSVP in English on /en/rsvps and sends localized confirmation" do
    assert_difference("Rsvp.count", 1) do
      assert_emails 2 do
        post rsvps_url(locale: :en),
             params: {
               rsvp: {
                 guest_name: "Sarah & Tom",
                 email: "sarah@example.com",
                 attending: true,
                 dietary_notes: "",
                 song_request: ""
               }
             },
             as: :json
      end
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "Thank you, Sarah & Tom. We cannot wait to celebrate with you in Barranquilla.", body["message"]
    assert_nil body["whatsapp_url"]

    guest_mail = ActionMailer::Base.deliveries.find { |m| m.to == [ "sarah@example.com" ] }
    assert_equal "RSVP Confirmed — Rossimari & Roger · July 3, 2027", guest_mail.subject
  end

  test "returns formatted WhatsApp URL when RSVP_WHATSAPP_ENABLED is true" do
    original = ENV["RSVP_WHATSAPP_ENABLED"]
    ENV["RSVP_WHATSAPP_ENABLED"] = "true"

    post rsvps_url,
         params: {
           rsvp: {
             guest_name: "Carlos",
             email: "carlos@example.com",
             attending: false
           }
         },
         as: :json

    assert_response :created
    body = JSON.parse(response.body)
    wa_uri = URI.parse(body["whatsapp_url"])
    assert_equal "wa.me", wa_uri.host
    text = CGI.parse(wa_uri.query)["text"].first
    assert_includes text, "• Nombre: Carlos"
    assert_includes text, "• Asistencia: Lamentablemente no podré asistir"
  ensure
    ENV["RSVP_WHATSAPP_ENABLED"] = original
  end

  test "rejects invalid RSVP with localized errors via JSON" do
    assert_no_difference("Rsvp.count") do
      assert_no_emails do
        post rsvps_url,
             params: { rsvp: { guest_name: "", email: "bad", attending: true } },
             as: :json
      end
    end

    assert_response :unprocessable_entity
    body = JSON.parse(response.body)
    assert_includes body["errors"], "El nombre completo no puede estar en blanco"
    assert_includes body["errors"], "El correo electrónico no es válido"
  end

  test "creates RSVP via HTML form fallback" do
    assert_difference("Rsvp.count", 1) do
      assert_emails 2 do
        post rsvps_url,
             params: { rsvp: { guest_name: "Elena", email: "elena@example.com", attending: true } }
      end
    end

    assert_redirected_to root_url(anchor: "rsvp")
    assert_nil flash[:whatsapp_url]
  end

  test "hides fallback WhatsApp link and exposes email input on initial render" do
    phone = Rails.application.credentials.rsvp_whatsapp_number.to_s
    assert_not_empty phone

    get root_url
    assert_response :success
    assert_select "input#guest-email[type='email'][required]"
    assert_select "a#rsvp-whatsapp-fallback[hidden]"
    assert_not_includes response.body, phone
  end
end
