require "test_helper"
require "base64"
require "json"
require "openssl"

class GoogleWalletPassTest < ActiveSupport::TestCase
  setup do
    @rsa_key = OpenSSL::PKey::RSA.generate(2048)
    @issuer_id = "3388000000023270508"
    @service_email = "wallet-test@example.iam.gserviceaccount.com"
  end

  test "generates a validly RS256-signed Google Wallet save URL with table and guest details" do
    invitation = invitations(:camila_and_andres)
    pass = GoogleWalletPass.new(
      invitation,
      issuer_id: @issuer_id,
      service_account_email: @service_email,
      private_key_pem: @rsa_key.to_pem
    )

    url = pass.save_url
    assert url.start_with?("https://pay.google.com/gp/v/save/")

    jwt = url.delete_prefix("https://pay.google.com/gp/v/save/")
    header_b64, payload_b64, signature_b64 = jwt.split(".")
    assert_equal 3, jwt.split(".").size

    # Verify RS256 signature with matching public key
    signature = Base64.urlsafe_decode64(signature_b64)
    signing_input = "#{header_b64}.#{payload_b64}"
    assert @rsa_key.public_key.verify(OpenSSL::Digest.new("SHA256"), signature, signing_input)

    header = JSON.parse(Base64.urlsafe_decode64(header_b64))
    assert_equal({ "alg" => "RS256", "typ" => "JWT" }, header)

    claims = JSON.parse(Base64.urlsafe_decode64(payload_b64))
    assert_equal @service_email, claims["iss"]
    assert_equal "google", claims["aud"]
    assert_equal "savetowallet", claims["typ"]
    assert_equal [ "https://rossiyroger.com", "https://www.rossiyroger.com" ], claims["origins"]

    ticket_class = claims.dig("payload", "eventTicketClasses", 0)
    assert_equal "#{@issuer_id}.rossimari_roger_wedding_2027", ticket_class["id"]
    assert_equal "UNDER_REVIEW", ticket_class["reviewStatus"]
    assert_equal "#17180f", ticket_class["hexBackgroundColor"]
    assert_equal "https://rossiyroger.com/wallet/logo.png", ticket_class.dig("logo", "sourceUri", "uri")
    assert_equal "https://rossiyroger.com/wallet/hero.jpg", ticket_class.dig("heroImage", "sourceUri", "uri")
    assert_equal "2027-07-03T15:30:00-05:00", ticket_class.dig("dateTime", "start")

    ticket_object = claims.dig("payload", "eventTicketObjects", 0)
    assert_equal "#{@issuer_id}.invitation_#{invitation.token}", ticket_object["id"]
    assert_equal ticket_class["id"], ticket_object["classId"]
    assert_equal "Camila y Andrés", ticket_object["ticketHolderName"]
    assert_equal "2 / 2", ticket_object["ticketNumber"]
    assert_equal "Mesa 4 — Amigos", ticket_object.dig("seatInfo", "section", "defaultValue", "value")
    assert_equal "2 invitados", ticket_object.dig("seatInfo", "seat", "defaultValue", "value")
    assert_equal "QR_CODE", ticket_object.dig("barcode", "type")
    assert_equal invitation.public_url, ticket_object.dig("barcode", "value")

    guests_module = ticket_object["textModulesData"].find { |m| m["id"] == "guests" }
    assert_equal "Camila Pérez, Andrés Gómez", guests_module.dig("localizedBody", "defaultValue", "value")
  end

  test "uses English defaults and TBA section when English invitation has no table assigned" do
    invitation = invitations(:english_couple)
    guests(:sarah).update!(attending: true)
    guests(:sarah_plus_one).update!(attending: false)

    pass = GoogleWalletPass.new(
      invitation.reload,
      issuer_id: @issuer_id,
      service_account_email: @service_email,
      private_key_pem: @rsa_key.to_pem
    )

    claims = pass.jwt_claims
    ticket_object = claims.dig(:payload, :eventTicketObjects, 0)
    assert_equal "TBA", ticket_object.dig(:seatInfo, :section, :defaultValue, :value)
    assert_equal "1 guest", ticket_object.dig(:seatInfo, :seat, :defaultValue, :value)

    guests_module = ticket_object[:textModulesData].find { |m| m[:id] == "guests" }
    assert_equal "Sarah Miller", guests_module.dig(:localizedBody, :defaultValue, :value)
  end

  test "raises ConfigurationError when credentials are blank" do
    pass = GoogleWalletPass.new(
      invitations(:camila_and_andres),
      issuer_id: "",
      service_account_email: "",
      private_key_pem: ""
    )

    assert_raises(GoogleWalletPass::ConfigurationError) { pass.save_url }
  end
end
