require "administrate/base_dashboard"

class RsvpDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    id: Field::Number,
    guest_name: Field::String,
    email: Field::Email,
    attending: Field::Boolean,
    dietary_notes: Field::Text,
    song_request: Field::String,
    created_at: Field::DateTime,
    updated_at: Field::DateTime
  }.freeze

  COLLECTION_ATTRIBUTES = %i[
    guest_name
    email
    attending
    dietary_notes
    song_request
    created_at
  ].freeze

  SHOW_PAGE_ATTRIBUTES = %i[
    id
    guest_name
    email
    attending
    dietary_notes
    song_request
    created_at
    updated_at
  ].freeze

  FORM_ATTRIBUTES = %i[
    guest_name
    email
    attending
    dietary_notes
    song_request
  ].freeze

  COLLECTION_FILTERS = {
    attending: ->(resources) { resources.attending },
    declined: ->(resources) { resources.declined }
  }.freeze

  def display_resource(rsvp)
    rsvp.guest_name
  end
end
