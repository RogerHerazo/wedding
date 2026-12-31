module ApplicationHelper
  def rsvp_whatsapp_enabled?
    ENV["RSVP_WHATSAPP_ENABLED"] == "true"
  end

  def google_wallet_enabled?
    GoogleWalletPass.configured?
  end
end
