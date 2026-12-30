require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "validates presence, format, and uniqueness of email_address" do
    blank_user = User.new(email_address: "", password: "secret", password_confirmation: "secret")
    assert_not blank_user.valid?

    invalid_email = User.new(email_address: "not-an-email", password: "secret", password_confirmation: "secret")
    assert_not invalid_email.valid?

    duplicate = User.new(email_address: users(:one).email_address.upcase, password: "secret", password_confirmation: "secret")
    assert_not duplicate.valid?
  end

  test "authenticates with valid password" do
    assert_equal users(:one), User.authenticate_by(email_address: users(:one).email_address, password: "password")
    assert_nil User.authenticate_by(email_address: users(:one).email_address, password: "wrong")
  end
end
