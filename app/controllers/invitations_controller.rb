require "cgi"

class InvitationsController < ApplicationController
  allow_unauthenticated_access

  before_action :set_invitation

  rate_limit to: 6, within: 10.minutes, only: :update, with: :handle_rate_limit

  def show
    render "wedding/show"
  end

  def wallet
    unless GoogleWalletPass.configured?
      return redirect_to invitation_path(token: @invitation.token, anchor: "rsvp"), alert: I18n.t("wedding.rsvp.wallet_unavailable")
    end

    unless @invitation.any_attending?
      return redirect_to invitation_path(token: @invitation.token, anchor: "rsvp"), alert: I18n.t("wedding.rsvp.wallet_requires_attendance")
    end

    redirect_to GoogleWalletPass.new(@invitation).save_url, allow_other_host: true
  end

  def update
    unless @invitation.editable?
      return respond_with_error([ I18n.t("wedding.rsvp.deadline_passed") ])
    end

    errors = apply_rsvp_updates
    if errors.any?
      return respond_with_error(errors)
    end

    deliver_rsvp_emails(@invitation)
    GoogleWalletSync.sync_invitation_safely(@invitation) if GoogleWalletSync.auto_sync_enabled?
    message = confirmation_message(@invitation)
    whatsapp_url = rsvp_whatsapp_enabled? ? build_whatsapp_url(@invitation) : nil
    wallet_url = (@invitation.any_attending? && GoogleWalletPass.configured?) ? invitation_wallet_path(token: @invitation.token) : nil

    respond_to do |format|
      format.json do
        render json: {
          id: @invitation.id,
          any_attending: @invitation.any_attending?,
          message: message,
          whatsapp_url: whatsapp_url,
          wallet_url: wallet_url
        }, status: :ok
      end
      format.html do
        flash[:whatsapp_url] = whatsapp_url if whatsapp_url.present?
        redirect_to invitation_path(token: @invitation.token, anchor: "rsvp"), notice: message
      end
    end
  end

  private

  def set_invitation
    @invitation = Invitation.includes(guests: :table).find_by(token: params[:token])
    return if @invitation

    respond_to do |format|
      format.json { render json: { errors: [ I18n.t("wedding.rsvp.not_found") ] }, status: :not_found }
      format.html { render file: Rails.public_path.join("404.html"), status: :not_found, layout: false }
    end
  end

  def switch_locale(&action)
    locale = extract_locale || invitation_default_locale || I18n.default_locale
    I18n.with_locale(locale, &action)
  end

  def invitation_default_locale
    inv = Invitation.find_by(token: params[:token])
    return nil unless inv

    requested = inv.locale.to_sym
    I18n.available_locales.include?(requested) ? requested : nil
  end

  def apply_rsvp_updates
    inv_params = params.fetch(:invitation, {}).permit(:email, :song_request)
    guests_input = params.dig(:invitation, :guests)
    guests_hash = guests_input.respond_to?(:to_unsafe_h) ? guests_input.to_unsafe_h : {}

    errors = []
    @invitation.assign_attributes(
      email: inv_params[:email],
      song_request: inv_params[:song_request],
      responded_at: Time.current
    )

    if @invitation.email.blank?
      errors << I18n.t("wedding.rsvp.email_required")
    end

    @invitation.guests.each do |guest|
      row = guests_hash[guest.id.to_s] || {}
      attending_raw = row["attending"]

      if attending_raw.nil? || attending_raw.to_s.strip.empty?
        errors << I18n.t("wedding.rsvp.guest_attendance_required", name: guest.full_name)
      else
        guest.attending = ActiveModel::Type::Boolean.new.cast(attending_raw)
      end

      guest.dietary_notes = row["dietary_notes"].to_s.strip.presence
      if guest.allow_name_edit? && row["full_name"].present?
        guest.full_name = row["full_name"].to_s.strip
      end
    end

    return errors if errors.any?

    GoogleWalletSync.without_auto_sync do
      ActiveRecord::Base.transaction do
        @invitation.save!
        @invitation.guests.each(&:save!)
      end
    end

    []
  rescue ActiveRecord::RecordInvalid => e
    e.record.errors.full_messages
  end

  def respond_with_error(errors)
    respond_to do |format|
      format.json { render json: { errors: errors }, status: :unprocessable_entity }
      format.html do
        flash.now[:alert] = errors.to_sentence
        render "wedding/show", status: :unprocessable_entity
      end
    end
  end

  def handle_rate_limit
    respond_to do |format|
      format.json { render json: { errors: [ I18n.t("wedding.rsvp.rate_limited") ] }, status: :too_many_requests }
      format.html do
        flash.now[:alert] = I18n.t("wedding.rsvp.rate_limited")
        render "wedding/show", status: :too_many_requests
      end
    end
  end

  def rsvp_whatsapp_enabled?
    ENV["RSVP_WHATSAPP_ENABLED"] == "true"
  end

  def deliver_rsvp_emails(invitation)
    deliver_safely("couple_notification", invitation) { RsvpMailer.couple_notification(invitation).deliver_now }
    deliver_safely("guest_confirmation", invitation) { RsvpMailer.guest_confirmation(invitation).deliver_now }
  end

  def deliver_safely(label, invitation)
    yield
  rescue StandardError => e
    Rails.logger.error("[RsvpMailer] Failed to deliver #{label} for Invitation ##{invitation.id}: #{e.class}: #{e.message}")
  end

  def confirmation_message(invitation)
    key = invitation.any_attending? ? "wedding.rsvp.accepted_message" : "wedding.rsvp.declined_message"
    I18n.t(key, name: invitation.label)
  end

  def build_whatsapp_url(invitation)
    phone = whatsapp_phone_number
    return nil if phone.blank?

    encoded_text = CGI.escape(whatsapp_message(invitation)).gsub("+", "%20")
    "https://wa.me/#{phone}?text=#{encoded_text}"
  end

  def whatsapp_phone_number
    raw = ENV["RSVP_WHATSAPP_NUMBER"].presence || Rails.application.credentials.rsvp_whatsapp_number
    raw.to_s.gsub(/\D/, "")
  end

  def whatsapp_message(invitation)
    intro_key = invitation.any_attending? ? "wedding.rsvp.whatsapp.accepted_intro" : "wedding.rsvp.whatsapp.declined_intro"
    guest_lines = invitation.guests.map do |guest|
      status = I18n.t(guest.attending? ? "wedding.rsvp.attendance_yes" : "wedding.rsvp.attendance_no")
      line = "• #{guest.full_name}: #{status}"
      line += " (#{guest.dietary_notes})" if guest.dietary_notes.present?
      line
    end
    guest_lines << I18n.t("wedding.rsvp.whatsapp.song_line", value: invitation.song_request.strip) if invitation.song_request.present?

    "#{I18n.t(intro_key)}\n\n#{guest_lines.join("\n")}"
  end
end
