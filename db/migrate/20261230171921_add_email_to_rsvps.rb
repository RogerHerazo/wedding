class AddEmailToRsvps < ActiveRecord::Migration[8.1]
  def change
    add_column :rsvps, :email, :string
  end
end
