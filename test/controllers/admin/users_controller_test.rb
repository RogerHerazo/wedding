require "test_helper"

module Admin
  class UsersControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = users(:one)
      @other_user = users(:two)
    end

    test "redirects unauthenticated requests to sign in" do
      get admin_users_path
      assert_redirected_to new_session_path
    end

    test "authenticated admin can list and view users without exposing password digest" do
      sign_in_as(@user)

      get admin_users_path
      assert_response :success
      assert_includes response.body, @user.email_address
      assert_not_includes response.body, @user.password_digest

      get admin_user_path(@user)
      assert_response :success
      assert_includes response.body, @user.email_address
      assert_not_includes response.body, @user.password_digest

      get new_admin_user_path
      assert_response :success

      get edit_admin_user_path(@user)
      assert_response :success
      assert_not_includes response.body, @user.password_digest
    end

    test "authenticated admin can create a user and edit email without changing password" do
      sign_in_as(@user)

      assert_difference("User.count", 1) do
        post admin_users_path, params: {
          user: {
            email_address: "planner@example.com",
            password: "initial-password",
            password_confirmation: "initial-password"
          }
        }
      end
      created = User.find_by!(email_address: "planner@example.com")
      assert_redirected_to admin_user_path(created)
      original_digest = created.password_digest

      patch admin_user_path(created), params: {
        user: {
          email_address: "coordinator@example.com",
          password: "",
          password_confirmation: ""
        }
      }
      assert_redirected_to admin_user_path(created)
      created.reload
      assert_equal "coordinator@example.com", created.email_address
      assert_equal original_digest, created.password_digest
    end

    test "authenticated admin can delete another user but not themselves" do
      sign_in_as(@user)

      assert_no_difference("User.count") do
        delete admin_user_path(@user)
      end
      assert_redirected_to admin_users_path

      assert_difference("User.count", -1) do
        delete admin_user_path(@other_user)
      end
      assert_redirected_to admin_users_path
    end
  end
end
