require "test_helper"

module Admin
  class RsvpsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = users(:one)
      @rsvp = rsvps(:attending_guest)
    end

    test "redirects unauthenticated requests to sign in" do
      get admin_root_path
      assert_redirected_to new_session_path

      get admin_rsvps_path
      assert_redirected_to new_session_path

      get admin_rsvp_path(@rsvp)
      assert_redirected_to new_session_path

      assert_no_difference("Rsvp.count") do
        post admin_rsvps_path, params: { rsvp: { guest_name: "Sneaky", attending: true } }
      end
      assert_redirected_to new_session_path

      assert_no_difference("Rsvp.count") do
        delete admin_rsvp_path(@rsvp)
      end
      assert_redirected_to new_session_path
    end

    test "authenticated admin can view index and filter RSVPs" do
      sign_in_as(@user)

      get admin_root_path
      assert_response :success
      assert_includes response.body, @rsvp.guest_name
      assert_includes response.body, @user.email_address
      assert_select "form[action='#{session_path}']"

      get admin_rsvps_path(search: "attending:")
      assert_response :success
      assert_includes response.body, rsvps(:attending_guest).guest_name
      assert_not_includes response.body, rsvps(:declined_guest).guest_name

      get admin_rsvps_path(search: "declined:")
      assert_response :success
      assert_includes response.body, rsvps(:declined_guest).guest_name
      assert_not_includes response.body, rsvps(:attending_guest).guest_name
    end

    test "authenticated admin can show, create, update, and destroy an RSVP" do
      sign_in_as(@user)

      get admin_rsvp_path(@rsvp)
      assert_response :success
      assert_includes response.body, @rsvp.guest_name

      get new_admin_rsvp_path
      assert_response :success

      get edit_admin_rsvp_path(@rsvp)
      assert_response :success

      assert_difference("Rsvp.count", 1) do
        post admin_rsvps_path, params: {
          rsvp: {
            guest_name: "María López",
            email: "maria@example.com",
            attending: true,
            dietary_notes: "Vegetariana",
            song_request: "La Gota Fría"
          }
        }
      end
      created = Rsvp.find_by!(guest_name: "María López")
      assert_redirected_to admin_rsvp_path(created)

      patch admin_rsvp_path(created), params: {
        rsvp: { attending: false, dietary_notes: "" }
      }
      assert_redirected_to admin_rsvp_path(created)
      assert_equal false, created.reload.attending

      assert_difference("Rsvp.count", -1) do
        delete admin_rsvp_path(created)
      end
      assert_redirected_to admin_rsvps_path
    end
  end
end
