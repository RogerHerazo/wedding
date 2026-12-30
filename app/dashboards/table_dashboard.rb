require "administrate/base_dashboard"

class TableDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    id: Field::Number,
    name: Field::String,
    capacity: Field::Number,
    occupancy_summary: Field::String.with_options(searchable: false),
    notes: Field::Text,
    guests: Field::HasMany,
    created_at: Field::DateTime,
    updated_at: Field::DateTime
  }.freeze

  COLLECTION_ATTRIBUTES = %i[
    name
    occupancy_summary
    capacity
    notes
  ].freeze

  SHOW_PAGE_ATTRIBUTES = %i[
    id
    name
    occupancy_summary
    capacity
    notes
    guests
    created_at
    updated_at
  ].freeze

  FORM_ATTRIBUTES = %i[
    name
    capacity
    notes
  ].freeze

  def display_resource(table)
    table.name
  end
end
