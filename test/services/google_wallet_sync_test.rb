require "test_helper"
require "json"
require "openssl"
require "base64"

class GoogleWalletSyncTest < ActiveSupport::TestCase
  setup do
    GoogleWalletSync.reset_token_cache!
    @rsa_key = OpenSSL::PKey::RSA.generate(2048)
    @issuer_id = "3388000000023270508"
    @service_email = "wallet-test@example.iam.gserviceaccount.com"
  end

  teardown do
    GoogleWalletSync.reset_token_cache!
  end

  test "sync_invitation exchanges OAuth JWT assertion, caches token, and PATCHes active eventTicketObject" do
    requests = []
    requester = lambda do |method, uri, headers, body|
      requests << { method: method, uri: uri.to_s, headers: headers, body: body }
      if uri.to_s == GoogleWalletSync::TOKEN_URI.to_s
        [ 200, JSON.generate(access_token: "ya29.test-token", expires_in: 3600) ]
      else
        [ 200, JSON.generate(id: "ok") ]
      end
    end

    sync = GoogleWalletSync.new(
      issuer_id: @issuer_id,
      service_account_email: @service_email,
      private_key_pem: @rsa_key.to_pem,
      http_requester: requester
    )

    invitation = invitations(:camila_and_andres)
    assert_equal :updated, sync.sync_invitation(invitation, notify: true)
    # Second call reuses cached OAuth token
    assert_equal :updated, sync.sync_invitation(invitation)

    assert_equal 3, requests.size

    # Verify OAuth JWT assertion signature
    token_req = requests[0]
    assert_equal :post, token_req[:method]
    form_params = URI.decode_www_form(token_req[:body]).to_h
    assert_equal "urn:ietf:params:oauth:grant-type:jwt-bearer", form_params["grant_type"]
    h_b64, p_b64, s_b64 = form_params["assertion"].split(".")
    assert @rsa_key.public_key.verify(OpenSSL::Digest.new("SHA256"), Base64.urlsafe_decode64(s_b64), "#{h_b64}.#{p_b64}")
    jwt_claims = JSON.parse(Base64.urlsafe_decode64(p_b64))
    assert_equal @service_email, jwt_claims["iss"]
    assert_equal GoogleWalletSync::WALLET_SCOPE, jwt_claims["scope"]

    # Verify PATCH request for invitation object with notifyPreference
    patch_req = requests[1]
    assert_equal :patch, patch_req[:method]
    assert_equal "Bearer ya29.test-token", patch_req[:headers]["Authorization"]
    assert_includes patch_req[:uri], "/eventTicketObject/#{@issuer_id}.invitation_#{invitation.token}"
    patch_payload = JSON.parse(patch_req[:body])
    assert_equal "ACTIVE", patch_payload["state"]
    assert_equal "NOTIFY_ON_UPDATE", patch_payload["notifyPreference"]
    assert_equal "Mesa 4 — Amigos", patch_payload.dig("seatInfo", "section", "defaultValue", "value")
  end

  test "sync_invitation marks declined invitation INACTIVE and handles 404 as :not_saved" do
    captured_payload = nil
    requester = lambda do |_method, uri, _headers, body|
      if uri.to_s == GoogleWalletSync::TOKEN_URI.to_s
        [ 200, JSON.generate(access_token: "ya29.test-token", expires_in: 3600) ]
      else
        captured_payload = JSON.parse(body)
        [ 404, JSON.generate(error: { code: 404, message: "Not found" }) ]
      end
    end

    sync = GoogleWalletSync.new(
      issuer_id: @issuer_id,
      service_account_email: @service_email,
      private_key_pem: @rsa_key.to_pem,
      http_requester: requester
    )

    result = sync.sync_invitation(invitations(:carlos_solo))
    assert_equal :not_saved, result
    assert_equal "INACTIVE", captured_payload["state"]
  end

  test "sync_class PATCHes existing class with UNDER_REVIEW and POSTs on 404" do
    requests = []
    requester = lambda do |method, uri, _headers, body|
      requests << { method: method, uri: uri.to_s, body: body }
      if uri.to_s == GoogleWalletSync::TOKEN_URI.to_s
        [ 200, JSON.generate(access_token: "ya29.test-token", expires_in: 3600) ]
      elsif method == :patch
        [ 404, "{}" ]
      else
        [ 200, JSON.generate(id: "created") ]
      end
    end

    sync = GoogleWalletSync.new(
      issuer_id: @issuer_id,
      service_account_email: @service_email,
      private_key_pem: @rsa_key.to_pem,
      http_requester: requester
    )

    assert_equal :created, sync.sync_class
    patch_body = JSON.parse(requests[1][:body])
    post_body = JSON.parse(requests[2][:body])
    assert_equal "UNDER_REVIEW", patch_body["reviewStatus"]
    assert_equal "UNDER_REVIEW", post_body["reviewStatus"]
  end
end
