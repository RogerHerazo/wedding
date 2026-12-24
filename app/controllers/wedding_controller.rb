class WeddingController < ApplicationController
  def show
    @rsvp = Rsvp.new
  end
end
