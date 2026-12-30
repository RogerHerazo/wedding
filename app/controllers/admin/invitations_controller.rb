module Admin
  class InvitationsController < Admin::ApplicationController
    def scoped_resource
      resource_class.includes(:guests)
    end

    def default_sorting_attribute
      :created_at
    end

    def default_sorting_direction
      :desc
    end
  end
end
