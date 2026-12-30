module Admin
  class UsersController < Admin::ApplicationController
    def destroy
      if requested_resource == current_user
        redirect_to admin_users_path, alert: t("admin.users.cannot_delete_self")
      else
        super
      end
    end

    private

    def resource_params
      permitted = super
      if action_name == "update" && permitted[:password].blank? && permitted[:password_confirmation].blank?
        permitted.except(:password, :password_confirmation)
      else
        permitted
      end
    end
  end
end
