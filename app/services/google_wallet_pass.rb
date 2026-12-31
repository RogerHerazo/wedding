require "base64"
require "json"
require "openssl"

class GoogleWalletPass
  CLASS_SUFFIX = "rossimari_roger_wedding_2027"
  BASE_URL = "https://rossiyroger.com"
  SAVE_BASE_URL = "https://pay.google.com/gp/v/save/"
  ORIGINS = [
    "https://rossiyroger.com",
    "https://www.rossiyroger.com"
  ].freeze

  CHURCH_MAP_URL = "https://maps.app.goo.gl/p49JYpc8MsFBraPx7"
  RECEPTION_MAP_URL = "https://www.google.com/maps/place/Country+International+Hotel/@11.0011692,-74.8081908,17z/"

  class ConfigurationError < StandardError; end

  def self.configured?
    issuer_id.present? && service_account_email.present? && private_key_pem.present?
  end

  def self.issuer_id
    ENV["GOOGLE_WALLET_ISSUER_ID"].presence ||
      Rails.application.credentials.dig(:google_wallet, :issuer_id).presence
  end

  def self.service_account_email
    ENV["GOOGLE_WALLET_SERVICE_ACCOUNT_EMAIL"].presence ||
      Rails.application.credentials.dig(:google_wallet, :service_account_email).presence
  end

  def self.private_key_pem
    raw = ENV["GOOGLE_WALLET_PRIVATE_KEY"].presence ||
      Rails.application.credentials.dig(:google_wallet, :private_key).presence
    return nil if raw.blank?

    raw.to_s.gsub('\n', "\n")
  end

  def initialize(invitation, issuer_id: self.class.issuer_id, service_account_email: self.class.service_account_email, private_key_pem: self.class.private_key_pem)
    @invitation = invitation
    @issuer_id = issuer_id.to_s.strip
    @service_account_email = service_account_email.to_s.strip
    @private_key_pem = private_key_pem.to_s
  end

  def save_url
    "#{SAVE_BASE_URL}#{signed_jwt}"
  end

  def signed_jwt(issued_at: Time.now.to_i)
    validate_configuration!

    header = { alg: "RS256", typ: "JWT" }
    claims = jwt_claims(issued_at: issued_at)

    signing_input = "#{base64url(JSON.generate(header))}.#{base64url(JSON.generate(claims))}"
    key = OpenSSL::PKey::RSA.new(@private_key_pem)
    signature = key.sign(OpenSSL::Digest.new("SHA256"), signing_input)

    "#{signing_input}.#{base64url(signature)}"
  end

  def pass_class_id
    "#{@issuer_id}.#{CLASS_SUFFIX}"
  end

  def pass_object_id
    safe_token = @invitation.token.to_s.gsub(/[^A-Za-z0-9._-]/, "_")
    "#{@issuer_id}.invitation_#{safe_token}"
  end

  def jwt_claims(issued_at: Time.now.to_i)
    {
      iss: @service_account_email,
      aud: "google",
      typ: "savetowallet",
      iat: issued_at,
      origins: ORIGINS,
      payload: {
        eventTicketClasses: [ event_ticket_class_payload(include_review_status: true) ],
        eventTicketObjects: [ event_ticket_object_payload ]
      }
    }
  end

  def event_ticket_class_payload(include_review_status: true)
    payload = {
      id: pass_class_id,
      issuerName: "Rossimari & Roger",
      eventName: localized(
        es: "Boda de Rossimari y Roger",
        en: "Rossimari & Roger's Wedding"
      ),
      logo: {
        sourceUri: { uri: "#{BASE_URL}/wallet/logo.png" },
        contentDescription: localized(es: "Monograma R & R", en: "R & R Monogram")
      },
      heroImage: {
        sourceUri: { uri: "#{BASE_URL}/wallet/hero.jpg" },
        contentDescription: localized(es: "Rossimari y Roger", en: "Rossimari and Roger")
      },
      hexBackgroundColor: "#17180f",
      venue: {
        name: localized(
          es: "Iglesia La Torcoroma · Hotel Country International",
          en: "Iglesia La Torcoroma · Hotel Country International"
        ),
        address: localized(
          es: "Alto Prado, Barranquilla, Atlántico, Colombia",
          en: "Alto Prado, Barranquilla, Atlántico, Colombia"
        )
      },
      dateTime: {
        doorsOpen: "2027-07-03T15:00:00-05:00",
        start: "2027-07-03T15:30:00-05:00",
        end: "2027-07-04T03:00:00-05:00"
      },
      locations: [
        { latitude: 11.005425, longitude: -74.817309 },
        { latitude: 11.001169, longitude: -74.808191 }
      ]
    }
    payload[:reviewStatus] = "UNDER_REVIEW" if include_review_status
    payload
  end

  def event_ticket_object_payload
    attending_guests = @invitation.guests.select(&:attending?)
    count = attending_guests.size
    table_names = attending_guests.filter_map { |guest| guest.table&.name }.uniq

    section_value =
      if table_names.any?
        joined = table_names.join(" · ")
        localized(es: joined, en: joined, primary: invitation_primary_locale)
      else
        localized(es: "Por asignar", en: "TBA", primary: invitation_primary_locale)
      end

    seat_value = localized(
      es: count == 1 ? "1 invitado" : "#{count} invitados",
      en: count == 1 ? "1 guest" : "#{count} guests",
      primary: invitation_primary_locale
    )

    guest_names = attending_guests.map(&:full_name).join(", ")
    guest_names = @invitation.label if guest_names.blank?

    {
      id: pass_object_id,
      classId: pass_class_id,
      state: @invitation.any_attending? ? "ACTIVE" : "INACTIVE",
      ticketHolderName: @invitation.label,
      ticketNumber: @invitation.seats_summary,
      seatInfo: {
        section: section_value,
        seat: seat_value
      },
      barcode: {
        type: "QR_CODE",
        value: @invitation.public_url(base_url: BASE_URL),
        alternateText: "rossiyroger.com"
      },
      textModulesData: [
        {
          id: "guests",
          localizedHeader: localized(es: "Invitados confirmados", en: "Confirmed guests", primary: invitation_primary_locale),
          localizedBody: localized(es: guest_names, en: guest_names, primary: invitation_primary_locale)
        },
        {
          id: "ceremony",
          localizedHeader: localized(es: "Ceremonia · 3:30 PM", en: "Ceremony · 3:30 PM", primary: invitation_primary_locale),
          localizedBody: localized(
            es: "Parroquia La Torcoroma · Calle 84 #51-45, Alto Prado",
            en: "Iglesia La Torcoroma · Calle 84 #51-45, Alto Prado",
            primary: invitation_primary_locale
          )
        },
        {
          id: "reception",
          localizedHeader: localized(es: "Recepción · 6:00 PM", en: "Reception · 6:00 PM", primary: invitation_primary_locale),
          localizedBody: localized(
            es: "Hotel Country International · Carrera 52 #75-30, Alto Prado",
            en: "Hotel Country International · Carrera 52 #75-30, Alto Prado",
            primary: invitation_primary_locale
          )
        }
      ],
      linksModuleData: {
        uris: [
          {
            id: "invitation",
            uri: @invitation.public_url(base_url: BASE_URL),
            localizedDescription: localized(es: "Ver o actualizar invitación", en: "View or update invitation", primary: invitation_primary_locale)
          },
          {
            id: "church_map",
            uri: CHURCH_MAP_URL,
            localizedDescription: localized(es: "Mapa · Iglesia La Torcoroma", en: "Map · Iglesia La Torcoroma", primary: invitation_primary_locale)
          },
          {
            id: "reception_map",
            uri: RECEPTION_MAP_URL,
            localizedDescription: localized(es: "Mapa · Hotel Country International", en: "Map · Hotel Country International", primary: invitation_primary_locale)
          }
        ]
      }
    }
  end

  private

  def validate_configuration!
    if @issuer_id.blank? || @service_account_email.blank? || @private_key_pem.blank?
      raise ConfigurationError, "Google Wallet credentials are not configured"
    end
  end

  def invitation_primary_locale
    @invitation.locale == "en" ? :en : :es
  end

  def localized(es:, en:, primary: :es)
    if primary == :en
      {
        defaultValue: { language: "en-US", value: en },
        translatedValues: [ { language: "es-CO", value: es } ]
      }
    else
      {
        defaultValue: { language: "es-CO", value: es },
        translatedValues: [ { language: "en-US", value: en } ]
      }
    end
  end

  def base64url(bytes)
    Base64.urlsafe_encode64(bytes, padding: false)
  end
end
