require "test_helper"

class RsvpTest < ActiveSupport::TestCase
  test "valid with guest name and attending status" do
    rsvp = Rsvp.new(guest_name: "Sarah & Tom", attending: true, dietary_notes: "Vegetarian", song_request: "September")
    assert rsvp.valid?
  end

  test "invalid without guest name" do
    rsvp = Rsvp.new(guest_name: "", attending: true)
    assert_not rsvp.valid?
    assert_includes rsvp.errors[:guest_name], I18n.t("errors.messages.blank")
  end

  test "scopes filter attending and declined" do
    attending = Rsvp.create!(guest_name: "Claire", attending: true)
    declined = Rsvp.create!(guest_name: "Lucas", attending: false)

    assert_includes Rsvp.attending, attending
    assert_not_includes Rsvp.attending, declined
    assert_includes Rsvp.declined, declined
    assert_not_includes Rsvp.declined, attending
  end
end
