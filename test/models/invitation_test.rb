require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  test "generates a unique high-entropy token automatically" do
    inv = Invitation.create!(label: "Familia Navarro", locale: "es")
    assert inv.token.present?
    assert_operator inv.token.length, :>=, 20
  end

  test "normalizes email and validates locale" do
    inv = Invitation.new(label: "Test", locale: "es", email: "  Guest@Example.com ")
    assert inv.valid?
    assert_equal "guest@example.com", inv.email

    inv.locale = "fr"
    assert_not inv.valid?
  end

  test "editable respects the April 30, 2027 deadline" do
    inv = invitations(:camila_and_andres)
    assert inv.editable?(at: Time.iso8601("2027-04-30T23:59:59-05:00"))
    assert_not inv.editable?(at: Time.iso8601("2027-05-01T00:00:00-05:00"))
  end

  test "computes seats summary and occupancy accurately" do
    inv = invitations(:camila_and_andres)
    assert_equal "2 / 2", inv.seats_summary
    assert inv.any_attending?
    assert_not inv.all_declined?

    table = tables(:friends_table)
    assert_equal "2 / 8", table.occupancy_summary
    assert_not table.over_capacity?
  end
end
