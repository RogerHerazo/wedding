require "cgi"

class Invitation < ApplicationRecord
  DEFAULT_DEADLINE_ISO = "2027-04-30T23:59:59-05:00"
  SUPPORTED_LOCALES = %w[es en].freeze

  has_many :guests, -> { order(:id) }, dependent: :destroy
  accepts_nested_attributes_for :guests, allow_destroy: true, reject_if: :all_blank

  normalizes :email, with: ->(email) { email.strip.downcase }

  before_validation :ensure_token, on: :create
  after_commit :sync_google_wallet_pass, on: :update, if: :wallet_relevant_change?

  validates :label, presence: true, length: { maximum: 150 }
  validates :token, presence: true, uniqueness: true
  validates :locale, inclusion: { in: SUPPORTED_LOCALES }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }, allow_blank: true
  validates :song_request, length: { maximum: 200 }, allow_blank: true
  validates :notes, length: { maximum: 1000 }, allow_blank: true

  scope :responded, -> { where.not(responded_at: nil) }
  scope :pending, -> { where(responded_at: nil) }

  def self.rsvp_deadline
    Time.iso8601(ENV.fetch("RSVP_DEADLINE", DEFAULT_DEADLINE_ISO))
  rescue ArgumentError
    Time.iso8601(DEFAULT_DEADLINE_ISO)
  end

  def responded?
    responded_at.present?
  end

  def editable?(at: Time.current)
    at <= self.class.rsvp_deadline
  end

  def any_attending?
    guests.any?(&:attending?)
  end

  def all_declined?
    guests.any? && guests.all? { |guest| guest.attending == false }
  end

  def attending_guests_count
    guests.count(&:attending?)
  end

  def seats_summary
    "#{attending_guests_count} / #{guests.size}"
  end

  def public_url(base_url: "https://rossiyroger.com")
    "#{base_url.chomp('/')}/i/#{token}"
  end

  def wallet_url(base_url: "https://rossiyroger.com")
    "#{base_url.chomp('/')}/i/#{token}/wallet"
  end

  def whatsapp_share_url(base_url: "https://rossiyroger.com")
    url = public_url(base_url: base_url)
    text = I18n.with_locale(locale.to_sym) do
      I18n.t("admin.invitations.whatsapp_share_message", label: label, url: url)
    end
    "https://wa.me/?text=#{CGI.escape(text).gsub('+', '%20')}"
  end

  private

  def ensure_token
    self.token ||= SecureRandom.urlsafe_base64(16)
  end

  def wallet_relevant_change?
    saved_change_to_label? || saved_change_to_locale?
  end

  def sync_google_wallet_pass
    return unless GoogleWalletSync.auto_sync_enabled?

    GoogleWalletSync.sync_invitation_safely(self)
  end
end
