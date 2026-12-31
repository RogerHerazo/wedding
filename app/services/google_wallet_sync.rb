require "base64"
require "json"
require "net/http"
require "openssl"
require "uri"

class GoogleWalletSync
  TOKEN_URI = URI("https://oauth2.googleapis.com/token").freeze
  API_BASE = "https://walletobjects.googleapis.com/walletobjects/v1"
  WALLET_SCOPE = "https://www.googleapis.com/auth/wallet_object.issuer"
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 8

  class ApiError < StandardError; end

  @token_mutex = Mutex.new
  @cached_token = nil
  @cached_token_expires_at = Time.at(0)

  class << self
    def auto_sync_enabled?
      return false if Thread.current[:google_wallet_sync_suppressed]
      return false if Rails.env.test? && ENV["GOOGLE_WALLET_AUTO_SYNC"] != "true"
      return false if ENV["GOOGLE_WALLET_AUTO_SYNC"] == "false"

      GoogleWalletPass.configured?
    end

    def without_auto_sync
      previous = Thread.current[:google_wallet_sync_suppressed]
      Thread.current[:google_wallet_sync_suppressed] = true
      yield
    ensure
      Thread.current[:google_wallet_sync_suppressed] = previous
    end

    def sync_invitation_safely(invitation, notify: false)
      return :skipped unless GoogleWalletPass.configured?

      new.sync_invitation(invitation, notify: notify)
    rescue StandardError => e
      Rails.logger.error("[GoogleWalletSync] Failed to sync Invitation ##{invitation.id}: #{e.class}: #{e.message}")
      :error
    end

    def sync_class_safely
      return :skipped unless GoogleWalletPass.configured?

      new.sync_class
    rescue StandardError => e
      Rails.logger.error("[GoogleWalletSync] Failed to sync EventTicketClass: #{e.class}: #{e.message}")
      :error
    end

    def reset_token_cache!
      @token_mutex.synchronize do
        @cached_token = nil
        @cached_token_expires_at = Time.at(0)
      end
    end

    def fetch_cached_token(email:, private_key_pem:, &fetcher)
      @token_mutex.synchronize do
        if @cached_token.present? && Time.now < @cached_token_expires_at
          return @cached_token
        end

        token, expires_in = fetcher.call(email, private_key_pem)
        @cached_token = token
        @cached_token_expires_at = Time.now + [ expires_in.to_i - 60, 60 ].max
        @cached_token
      end
    end
  end

  def initialize(
    issuer_id: GoogleWalletPass.issuer_id,
    service_account_email: GoogleWalletPass.service_account_email,
    private_key_pem: GoogleWalletPass.private_key_pem,
    http_requester: nil
  )
    @issuer_id = issuer_id.to_s.strip
    @service_account_email = service_account_email.to_s.strip
    @private_key_pem = private_key_pem.to_s
    @http_requester = http_requester || method(:perform_http_request)
  end

  # Updates the shared wedding EventTicketClass on Google Wallet (creates it if 404).
  # Google Wallet requires reviewStatus: "UNDER_REVIEW" on both create and patch.
  def sync_class
    validate_configuration!

    sample_invitation = Invitation.new(token: "class_sync", label: "Rossimari & Roger", locale: "es")
    pass = build_pass(sample_invitation)
    encoded_id = URI.encode_uri_component(pass.pass_class_id)
    patch_uri = URI("#{API_BASE}/eventTicketClass/#{encoded_id}")

    payload = pass.event_ticket_class_payload(include_review_status: true)
    status, body = request_json(:patch, patch_uri, payload)
    return :updated if status.between?(200, 299)

    if status == 404
      create_uri = URI("#{API_BASE}/eventTicketClass")
      create_status, create_body = request_json(:post, create_uri, payload)
      return :created if create_status.between?(200, 299)

      raise ApiError, "Google Wallet class create failed (#{create_status}): #{create_body}"
    end

    raise ApiError, "Google Wallet class update failed (#{status}): #{body}"
  end

  # Updates an already-saved EventTicketObject for this invitation.
  # Returns :not_saved if the guest has not added the pass to Google Wallet yet (HTTP 404).
  def sync_invitation(invitation, notify: false)
    validate_configuration!

    reloaded = Invitation.includes(guests: :table).find_by(id: invitation.id) || invitation
    pass = build_pass(reloaded)
    encoded_id = URI.encode_uri_component(pass.pass_object_id)
    uri = URI("#{API_BASE}/eventTicketObject/#{encoded_id}")

    payload = pass.event_ticket_object_payload
    if notify
      payload = payload.merge(notifyPreference: "NOTIFY_ON_UPDATE")
    end

    status, body = request_json(:patch, uri, payload)
    return :updated if status.between?(200, 299)
    return :not_saved if status == 404

    raise ApiError, "Google Wallet object update failed (#{status}): #{body}"
  end

  def access_token
    validate_configuration!

    self.class.fetch_cached_token(email: @service_account_email, private_key_pem: @private_key_pem) do |email, pem|
      exchange_service_account_token(email, pem)
    end
  end

  private

  def validate_configuration!
    if @issuer_id.blank? || @service_account_email.blank? || @private_key_pem.blank?
      raise GoogleWalletPass::ConfigurationError, "Google Wallet credentials are not configured"
    end
  end

  def build_pass(invitation)
    GoogleWalletPass.new(
      invitation,
      issuer_id: @issuer_id,
      service_account_email: @service_account_email,
      private_key_pem: @private_key_pem
    )
  end

  def exchange_service_account_token(email, pem)
    now = Time.now.to_i
    header = { alg: "RS256", typ: "JWT" }
    claims = {
      iss: email,
      scope: WALLET_SCOPE,
      aud: TOKEN_URI.to_s,
      iat: now,
      exp: now + 3600
    }

    signing_input = "#{base64url(JSON.generate(header))}.#{base64url(JSON.generate(claims))}"
    signature = OpenSSL::PKey::RSA.new(pem).sign(OpenSSL::Digest.new("SHA256"), signing_input)
    assertion = "#{signing_input}.#{base64url(signature)}"

    form_body = URI.encode_www_form(
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: assertion
    )

    status, body = @http_requester.call(
      :post,
      TOKEN_URI,
      { "Content-Type" => "application/x-www-form-urlencoded" },
      form_body
    )

    unless status.between?(200, 299)
      raise ApiError, "Google OAuth token exchange failed (#{status}): #{body}"
    end

    parsed = JSON.parse(body)
    token = parsed["access_token"]
    raise ApiError, "Google OAuth response missing access_token" if token.blank?

    [ token, parsed["expires_in"] || 3600 ]
  end

  def request_json(method, uri, payload)
    headers = {
      "Authorization" => "Bearer #{access_token}",
      "Content-Type" => "application/json",
      "Accept" => "application/json"
    }
    @http_requester.call(method, uri, headers, JSON.generate(payload))
  end

  def perform_http_request(method, uri, headers, body)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    request_class =
      case method
      when :post then Net::HTTP::Post
      when :patch then Net::HTTP::Patch
      when :put then Net::HTTP::Put
      when :get then Net::HTTP::Get
      else raise ArgumentError, "Unsupported HTTP method: #{method}"
      end

    request = request_class.new(uri.request_uri, headers)
    request.body = body if body.present?

    response = http.request(request)
    [ response.code.to_i, response.body.to_s ]
  end

  def base64url(bytes)
    Base64.urlsafe_encode64(bytes, padding: false)
  end
end
