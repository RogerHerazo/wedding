require "test_helper"
require "uri"
require "cgi"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  test "shows personalized invitation in its default locale with assigned table" do
    invitation = invitations(:camila_and_andres)

    get invitation_url(token: invitation.token)
    assert_response :success
    assert_select "html[lang='es']"
    assert_select "h3.rsvp-invite-label", "Camila y Andrés"
    assert_select "form#rsvp-form"
    assert_select ".rsvp-table-box", /Mesa 4 — Amigos/
    assert_select "#rsvp-wallet-box:not([hidden])"
    assert_select "a#rsvp-wallet-link[href='#{invitation_wallet_path(token: invitation.token)}']"
    assert_select "meta[name='robots'][content='noindex, nofollow']"
    assert_select "meta[property='og:title'][content='Estás invitado — Boda de Rossimari y Roger']"
    assert_select "meta[property='og:image'][content='https://rossiyroger.com/og-share.jpg']"
  end

  test "opens English invitation automatically in English" do
    invitation = invitations(:english_couple)

    get invitation_url(token: invitation.token)
    assert_response :success
    assert_select "html[lang='en']"
    assert_select "h1.page-title", "Rossimari and Roger"
    assert_select "h3.rsvp-invite-label", "Sarah & Tom"
    assert_select "input#guest-name-#{guests(:sarah_plus_one).id}"
    assert_select "div#guest-name-#{guests(:sarah).id}", "Sarah Miller"
  end

  test "returns 404 for unknown invitation token" do
    get invitation_url(token: "nonexistent-token")
    assert_response :not_found

    patch invitation_rsvp_url(token: "nonexistent-token"), params: {}, as: :json
    assert_response :not_found
  end

  test "updates guest responses, allows +1 name edit, blocks non-editable name swap, and sends 2 emails" do
    invitation = invitations(:english_couple)
    sarah = guests(:sarah)
    plus_one = guests(:sarah_plus_one)
    other_guest = guests(:carlos)

    assert_emails 2 do
      patch invitation_rsvp_url(token: invitation.token),
            params: {
              invitation: {
                email: "sarah@example.com",
                song_request: "Dancing Queen",
                guests: {
                  sarah.id.to_s => { full_name: "Attempted Swap", attending: "true", dietary_notes: "Vegetarian" },
                  plus_one.id.to_s => { full_name: "Tom Davis", attending: "false", dietary_notes: "" },
                  other_guest.id.to_s => { attending: "true" }
                }
              }
            },
            as: :json
    end

    assert_response :ok
    body = JSON.parse(response.body)
    assert_equal true, body["any_attending"]
    assert_nil body["whatsapp_url"]
    assert_equal invitation_wallet_path(token: invitation.token), body["wallet_url"]
    assert_equal "Thank you, Sarah & Tom. We cannot wait to celebrate with you in Barranquilla.", body["message"]

    invitation.reload
    assert_equal "sarah@example.com", invitation.email
    assert_equal "Dancing Queen", invitation.song_request
    assert invitation.responded?

    assert_equal "Sarah Miller", sarah.reload.full_name
    assert_equal true, sarah.attending
    assert_equal "Vegetarian", sarah.dietary_notes

    assert_equal "Tom Davis", plus_one.reload.full_name
    assert_equal false, plus_one.attending

    # Unrelated guest must remain untouched
    assert_equal false, other_guest.reload.attending
  end

  test "blocks edits after the RSVP deadline" do
    invitation = invitations(:camila_and_andres)

    travel_to Time.iso8601("2027-05-01T10:00:00-05:00") do
      get invitation_url(token: invitation.token)
      assert_response :success
      assert_select "form#rsvp-form", count: 0
      assert_select ".rsvp-readonly-list"

      assert_no_emails do
        patch invitation_rsvp_url(token: invitation.token),
              params: {
                invitation: {
                  email: "camila@example.com",
                  guests: {
                    guests(:camila).id.to_s => { attending: "false" },
                    guests(:andres).id.to_s => { attending: "false" }
                  }
                }
              },
              as: :json
      end

      assert_response :unprocessable_entity
      assert_equal true, guests(:camila).reload.attending
    end
  end

  test "returns formatted WhatsApp URL when RSVP_WHATSAPP_ENABLED is true" do
    original = ENV["RSVP_WHATSAPP_ENABLED"]
    ENV["RSVP_WHATSAPP_ENABLED"] = "true"
    invitation = invitations(:carlos_solo)

    patch invitation_rsvp_url(token: invitation.token),
          params: {
            invitation: {
              email: "carlos@example.com",
              guests: {
                guests(:carlos).id.to_s => { attending: "false" }
              }
            }
          },
          as: :json

    assert_response :ok
    body = JSON.parse(response.body)
    wa_uri = URI.parse(body["whatsapp_url"])
    assert_equal "wa.me", wa_uri.host
    text = CGI.parse(wa_uri.query)["text"].first
    assert_includes text, "• Carlos Mendoza: No podré asistir"
  ensure
    ENV["RSVP_WHATSAPP_ENABLED"] = original
  end

  test "requires email and attendance for every guest on the invitation" do
    invitation = invitations(:english_couple)

    assert_no_emails do
      patch invitation_rsvp_url(token: invitation.token),
            params: {
              invitation: {
                email: "",
                guests: {
                  guests(:sarah).id.to_s => { attending: "true" }
                }
              }
            },
            as: :json
    end

    assert_response :unprocessable_entity
    body = JSON.parse(response.body)
    assert_includes body["errors"], "Email address is required so we can send your confirmation."
    assert_includes body["errors"], "Please select whether Sarah's Guest will be attending."
  end

  test "redirects to Google Wallet save URL for attending invitation" do
    invitation = invitations(:camila_and_andres)

    get invitation_wallet_url(token: invitation.token)
    assert_response :redirect
    assert response.location.start_with?("https://pay.google.com/gp/v/save/")
  end

  test "redirects back to invitation when generating Google Wallet pass for declined invitation" do
    invitation = invitations(:carlos_solo)

    get invitation_wallet_url(token: invitation.token)
    assert_redirected_to invitation_url(token: invitation.token, anchor: "rsvp")
  end

  test "returns 404 for unknown token on wallet endpoint" do
    get invitation_wallet_url(token: "nonexistent-token")
    assert_response :not_found
  end
end
