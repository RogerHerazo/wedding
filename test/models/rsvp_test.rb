require "test_helper"

class RsvpTest < ActiveSupport::TestCase
  test "valid with guest name, email, and attending status" do
    rsvp = Rsvp.new(
      guest_name: "Sarah & Tom",
      email: "  Sarah@Example.com ",
      attending: true,
      dietary_notes: "Vegetarian",
      song_request: "September"
    )
    assert rsvp.valid?
    assert_equal "sarah@example.com", rsvp.email
  end

  test "invalid without guest name" do
    rsvp = Rsvp.new(guest_name: "", email: "guest@example.com", attending: true)
    assert_not rsvp.valid?
    assert_includes rsvp.errors[:guest_name], I18n.t("errors.messages.blank")
  end

  test "invalid without valid email" do
    rsvp = Rsvp.new(guest_name: "Camila", email: "not-an-email", attending: true)
    assert_not rsvp.valid?
    assert_includes rsvp.errors[:email], I18n.t("errors.messages.invalid")
  end

  test "scopes filter attending and declined" do
    attending = Rsvp.create!(guest_name: "Claire", email: "claire@example.com", attending: true)
    declined = Rsvp.create!(guest_name: "Lucas", email: "lucas@example.com", attending: false)

    assert_includes Rsvp.attending, attending
    assert_not_includes Rsvp.attending, declined
    assert_includes Rsvp.declined, declined
    assert_not_includes Rsvp.declined, attending
  end
end
