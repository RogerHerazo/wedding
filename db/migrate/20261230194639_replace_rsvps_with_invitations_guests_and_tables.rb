class ReplaceRsvpsWithInvitationsGuestsAndTables < ActiveRecord::Migration[8.1]
  def up
    drop_table :rsvps if table_exists?(:rsvps)

    create_table :tables do |t|
      t.string :name, null: false
      t.integer :capacity, null: false, default: 10
      t.text :notes

      t.timestamps
    end
    add_index :tables, :name, unique: true

    create_table :invitations do |t|
      t.string :label, null: false
      t.string :token, null: false
      t.string :locale, null: false, default: "es"
      t.string :email
      t.string :song_request
      t.datetime :responded_at
      t.text :notes

      t.timestamps
    end
    add_index :invitations, :token, unique: true

    create_table :guests do |t|
      t.references :invitation, null: false, foreign_key: true
      t.references :table, foreign_key: true
      t.string :full_name, null: false
      t.boolean :allow_name_edit, null: false, default: false
      t.boolean :attending
      t.text :dietary_notes

      t.timestamps
    end
  end

  def down
    drop_table :guests if table_exists?(:guests)
    drop_table :invitations if table_exists?(:invitations)
    drop_table :tables if table_exists?(:tables)

    create_table :rsvps do |t|
      t.string :guest_name, null: false
      t.string :email
      t.boolean :attending, null: false, default: true
      t.text :dietary_notes
      t.string :song_request

      t.timestamps
    end
  end
end
