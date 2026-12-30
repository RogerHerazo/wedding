class Rsvp < ApplicationRecord
  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :guest_name, presence: true, length: { maximum: 150 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  validates :attending, inclusion: { in: [ true, false ] }
  validates :dietary_notes, length: { maximum: 500 }, allow_blank: true
  validates :song_request, length: { maximum: 200 }, allow_blank: true

  scope :attending, -> { where(attending: true) }
  scope :declined, -> { where(attending: false) }
end
