require "administrate/base_dashboard"

class GuestDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    id: Field::Number,
    invitation: Field::BelongsTo,
    table: Field::BelongsTo,
    full_name: Field::String,
    allow_name_edit: Field::Boolean,
    attending: Field::Boolean,
    dietary_notes: Field::Text,
    created_at: Field::DateTime,
    updated_at: Field::DateTime
  }.freeze

  COLLECTION_ATTRIBUTES = %i[
    full_name
    invitation
    attending
    table
    dietary_notes
  ].freeze

  SHOW_PAGE_ATTRIBUTES = %i[
    id
    full_name
    invitation
    table
    attending
    allow_name_edit
    dietary_notes
    created_at
    updated_at
  ].freeze

  FORM_ATTRIBUTES = %i[
    invitation
    full_name
    allow_name_edit
    table
    attending
    dietary_notes
  ].freeze

  COLLECTION_FILTERS = {
    attending: ->(resources) { resources.attending },
    declined: ->(resources) { resources.declined },
    pending: ->(resources) { resources.pending },
    seated: ->(resources) { resources.seated },
    unseated: ->(resources) { resources.unseated }
  }.freeze

  def display_resource(guest)
    guest.full_name
  end
end
