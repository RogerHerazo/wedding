class WeddingController < ApplicationController
  allow_unauthenticated_access

  def show
    @invitation = nil
  end

  def support
  end
end
