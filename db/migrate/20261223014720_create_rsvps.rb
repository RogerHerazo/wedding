class CreateRsvps < ActiveRecord::Migration[8.1]
  def change
    create_table :rsvps do |t|
      t.string :guest_name, null: false
      t.boolean :attending, null: false, default: true
      t.text :dietary_notes
      t.string :song_request

      t.timestamps
    end
  end
end
