require "cgi"

class RsvpsController < ApplicationController
  allow_unauthenticated_access

  def create
    @rsvp = Rsvp.new(rsvp_params)

    if @rsvp.save
      deliver_rsvp_emails(@rsvp)
      message = confirmation_message(@rsvp)
      whatsapp_url = rsvp_whatsapp_enabled? ? build_whatsapp_url(@rsvp) : nil

      respond_to do |format|
        format.json do
          render json: {
            id: @rsvp.id,
            attending: @rsvp.attending,
            message: message,
            whatsapp_url: whatsapp_url
          }, status: :created
        end
        format.html do
          flash[:whatsapp_url] = whatsapp_url if whatsapp_url.present?
          redirect_to root_path(anchor: "rsvp"), notice: message
        end
      end
    else
      respond_to do |format|
        format.json { render json: { errors: @rsvp.errors.full_messages }, status: :unprocessable_entity }
        format.html { render "wedding/show", status: :unprocessable_entity }
      end
    end
  end

  private

  def rsvp_params
    params.require(:rsvp).permit(:guest_name, :email, :attending, :dietary_notes, :song_request)
  end

  def rsvp_whatsapp_enabled?
    ENV["RSVP_WHATSAPP_ENABLED"] == "true"
  end

  def deliver_rsvp_emails(rsvp)
    deliver_safely("couple_notification", rsvp) { RsvpMailer.couple_notification(rsvp).deliver_now }
    deliver_safely("guest_confirmation", rsvp) { RsvpMailer.guest_confirmation(rsvp).deliver_now }
  end

  def deliver_safely(label, rsvp)
    yield
  rescue StandardError => e
    Rails.logger.error("[RsvpMailer] Failed to deliver #{label} for RSVP ##{rsvp.id}: #{e.class}: #{e.message}")
  end

  def confirmation_message(rsvp)
    name = rsvp.guest_name.presence || I18n.t("wedding.rsvp.default_guest")
    key = rsvp.attending? ? "wedding.rsvp.accepted_message" : "wedding.rsvp.declined_message"
    I18n.t(key, name: name)
  end

  def build_whatsapp_url(rsvp)
    phone = whatsapp_phone_number
    return nil if phone.blank?

    encoded_text = CGI.escape(whatsapp_message(rsvp)).gsub("+", "%20")
    "https://wa.me/#{phone}?text=#{encoded_text}"
  end

  def whatsapp_phone_number
    raw = ENV["RSVP_WHATSAPP_NUMBER"].presence || Rails.application.credentials.rsvp_whatsapp_number
    raw.to_s.gsub(/\D/, "")
  end

  def whatsapp_message(rsvp)
    intro_key = rsvp.attending? ? "wedding.rsvp.whatsapp.accepted_intro" : "wedding.rsvp.whatsapp.declined_intro"
    attendance_label = I18n.t(rsvp.attending? ? "wedding.rsvp.attendance_yes" : "wedding.rsvp.attendance_no")

    details = [
      I18n.t("wedding.rsvp.whatsapp.name_line", value: rsvp.guest_name.strip),
      I18n.t("wedding.rsvp.whatsapp.attendance_line", value: attendance_label)
    ]
    details << I18n.t("wedding.rsvp.whatsapp.dietary_line", value: rsvp.dietary_notes.strip) if rsvp.dietary_notes.present?
    details << I18n.t("wedding.rsvp.whatsapp.song_line", value: rsvp.song_request.strip) if rsvp.song_request.present?

    "#{I18n.t(intro_key)}\n\n#{details.join("\n")}"
  end
end
