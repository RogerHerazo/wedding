class Rsvp < ApplicationRecord
  validates :guest_name, presence: true, length: { maximum: 150 }
  validates :attending, inclusion: { in: [ true, false ] }
  validates :dietary_notes, length: { maximum: 500 }, allow_blank: true
  validates :song_request, length: { maximum: 200 }, allow_blank: true

  scope :attending, -> { where(attending: true) }
  scope :declined, -> { where(attending: false) }
end
