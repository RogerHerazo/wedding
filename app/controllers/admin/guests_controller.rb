module Admin
  class GuestsController < Admin::ApplicationController
    def scoped_resource
      resource_class.includes(:invitation, :table)
    end

    def new
      resource = new_resource
      resource.invitation_id = params[:invitation_id] if params[:invitation_id].present?
      authorize_resource(resource)
      render locals: { page: Administrate::Page::Form.new(dashboard, resource) }
    end

    def default_sorting_attribute
      :created_at
    end

    def default_sorting_direction
      :desc
    end
  end
end
