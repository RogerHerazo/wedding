require "test_helper"

module Admin
  class InvitationsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = users(:one)
      @invitation = invitations(:camila_and_andres)
    end

    test "redirects unauthenticated requests to sign in" do
      get admin_root_path
      assert_redirected_to new_session_path

      get admin_invitations_path
      assert_redirected_to new_session_path

      get admin_guests_path
      assert_redirected_to new_session_path

      get admin_tables_path
      assert_redirected_to new_session_path
    end

    test "authenticated admin can manage invitations, guests, and tables" do
      sign_in_as(@user)

      get admin_root_path
      assert_response :success
      assert_includes response.body, @invitation.label

      get admin_invitations_path(search: "pending:")
      assert_response :success
      assert_select "td", /Sarah & Tom/
      assert_not_includes response.body, @invitation.label

      get admin_invitation_path(@invitation)
      assert_response :success
      assert_includes response.body, @invitation.token
      assert_includes response.body, "wa.me"

      assert_difference("Invitation.count", 1) do
        post admin_invitations_path, params: {
          invitation: { label: "Familia Herazo", locale: "es", email: "familia@example.com" }
        }
      end
      created_invitation = Invitation.find_by!(label: "Familia Herazo")
      assert_redirected_to admin_invitation_path(created_invitation)

      assert_difference("Table.count", 1) do
        post admin_tables_path, params: {
          table: { name: "Mesa 2 — Novios", capacity: 10 }
        }
      end
      created_table = Table.find_by!(name: "Mesa 2 — Novios")

      assert_difference("Guest.count", 1) do
        post admin_guests_path, params: {
          guest: {
            invitation_id: created_invitation.id,
            table_id: created_table.id,
            full_name: "Ana Herazo",
            allow_name_edit: false,
            attending: true
          }
        }
      end
      created_guest = Guest.find_by!(full_name: "Ana Herazo")
      assert_equal created_table, created_guest.table
    end

    test "authenticated admin can trigger manual Google Wallet sync for an invitation" do
      sign_in_as(@user)

      original = GoogleWalletSync.method(:sync_invitation_safely)
      GoogleWalletSync.define_singleton_method(:sync_invitation_safely) { |_inv, **_opts| :updated }

      post sync_wallet_admin_invitation_path(@invitation)
      assert_redirected_to admin_invitation_path(@invitation)
      assert_equal I18n.t("admin.invitations.wallet_sync_updated"), flash[:notice]
    ensure
      GoogleWalletSync.define_singleton_method(:sync_invitation_safely, original)
    end
  end
end
