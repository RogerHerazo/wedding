require "administrate/base_dashboard"

class InvitationDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    id: Field::Number,
    label: Field::String,
    token: Field::String,
    locale: Field::Select.with_options(collection: Invitation::SUPPORTED_LOCALES),
    email: Field::Email,
    song_request: Field::String,
    seats_summary: Field::String.with_options(searchable: false),
    responded_at: Field::DateTime,
    notes: Field::Text,
    guests: Field::HasMany,
    created_at: Field::DateTime,
    updated_at: Field::DateTime
  }.freeze

  COLLECTION_ATTRIBUTES = %i[
    label
    locale
    seats_summary
    email
    responded_at
  ].freeze

  SHOW_PAGE_ATTRIBUTES = %i[
    id
    label
    locale
    seats_summary
    email
    song_request
    responded_at
    notes
    guests
    created_at
    updated_at
  ].freeze

  FORM_ATTRIBUTES = %i[
    label
    locale
    email
    song_request
    notes
  ].freeze

  COLLECTION_FILTERS = {
    responded: ->(resources) { resources.responded },
    pending: ->(resources) { resources.pending }
  }.freeze

  def display_resource(invitation)
    invitation.label
  end
end
