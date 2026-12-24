require "test_helper"

class RsvpsControllerTest < ActionDispatch::IntegrationTest
  test "creates attending RSVP in Spanish by default via JSON" do
    assert_difference("Rsvp.count", 1) do
      post rsvps_url,
           params: { rsvp: { guest_name: "Camila y Andrés", attending: true, dietary_notes: "Sin mariscos", song_request: "La Rebelión" } },
           as: :json
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal true, body["attending"]
    assert_equal "Gracias, Camila y Andrés. ¡Qué alegría celebrar contigo en Barranquilla!", body["message"]
  end

  test "creates attending RSVP in English on /en/rsvps" do
    assert_difference("Rsvp.count", 1) do
      post rsvps_url(locale: :en),
           params: { rsvp: { guest_name: "Sarah & Tom", attending: true } },
           as: :json
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "Thank you, Sarah & Tom. We cannot wait to celebrate with you in Barranquilla.", body["message"]
  end

  test "creates declined RSVP in Spanish via JSON" do
    assert_difference("Rsvp.count", 1) do
      post rsvps_url,
           params: { rsvp: { guest_name: "Carlos", attending: false } },
           as: :json
    end

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal false, body["attending"]
    assert_equal "Gracias por avisarnos, Carlos. Te vamos a extrañar.", body["message"]
  end

  test "rejects invalid RSVP with localized error via JSON" do
    assert_no_difference("Rsvp.count") do
      post rsvps_url,
           params: { rsvp: { guest_name: "", attending: true } },
           as: :json
    end

    assert_response :unprocessable_entity
    body = JSON.parse(response.body)
    assert_includes body["errors"], "El nombre completo no puede estar en blanco"
  end

  test "creates RSVP via HTML form fallback" do
    assert_difference("Rsvp.count", 1) do
      post rsvps_url,
           params: { rsvp: { guest_name: "Elena", attending: true } }
    end

    assert_redirected_to root_url(anchor: "rsvp")
  end
end
