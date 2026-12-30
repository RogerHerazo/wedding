class RsvpsController < ApplicationController
  allow_unauthenticated_access

  def create
    @rsvp = Rsvp.new(rsvp_params)

    if @rsvp.save
      message = confirmation_message(@rsvp)
      respond_to do |format|
        format.json { render json: { id: @rsvp.id, attending: @rsvp.attending, message: message }, status: :created }
        format.html { redirect_to root_path(anchor: "rsvp"), notice: message }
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
    params.require(:rsvp).permit(:guest_name, :attending, :dietary_notes, :song_request)
  end

  def confirmation_message(rsvp)
    name = rsvp.guest_name.presence || I18n.t("wedding.rsvp.default_guest")
    key = rsvp.attending? ? "wedding.rsvp.accepted_message" : "wedding.rsvp.declined_message"
    I18n.t(key, name: name)
  end
end
