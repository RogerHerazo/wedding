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

    def sync_wallet
      invitation = requested_resource
      result = GoogleWalletSync.sync_invitation_safely(invitation)

      case result
      when :updated
        redirect_to admin_invitation_path(invitation), notice: t("admin.invitations.wallet_sync_updated")
      when :not_saved
        redirect_to admin_invitation_path(invitation), notice: t("admin.invitations.wallet_sync_not_saved")
      else
        redirect_to admin_invitation_path(invitation), alert: t("admin.invitations.wallet_sync_failed")
      end
    end
  end
end
