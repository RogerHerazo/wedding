module Admin
  class TablesController < Admin::ApplicationController
    def scoped_resource
      resource_class.includes(:guests)
    end

    def default_sorting_attribute
      :name
    end

    def default_sorting_direction
      :asc
    end
  end
end
