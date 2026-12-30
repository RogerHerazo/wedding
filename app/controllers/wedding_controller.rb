class WeddingController < ApplicationController
  allow_unauthenticated_access

  def show
    @rsvp = Rsvp.new
  end
end
