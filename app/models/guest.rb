class Guest < ApplicationRecord
  belongs_to :invitation
  belongs_to :table, optional: true

  validates :full_name, presence: true, length: { maximum: 150 }
  validates :dietary_notes, length: { maximum: 500 }, allow_blank: true

  scope :attending, -> { where(attending: true) }
  scope :declined, -> { where(attending: false) }
  scope :pending, -> { where(attending: nil) }
  scope :seated, -> { where.not(table_id: nil) }
  scope :unseated, -> { where(table_id: nil) }

  def status_key
    return :pending if attending.nil?

    attending ? :attending : :declined
  end
end
