module Admin
  class ApplicationController < Administrate::ApplicationController
    include Authentication

    helper_method :current_user

    private

    def current_user
      Current.user
    end
  end
end
