class Table < ApplicationRecord
  has_many :guests, -> { order(:full_name) }, dependent: :nullify

  after_commit :sync_seated_google_wallet_passes, on: :update, if: :saved_change_to_name?

  validates :name, presence: true, uniqueness: true, length: { maximum: 100 }
  validates :capacity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 50 }
  validates :notes, length: { maximum: 500 }, allow_blank: true

  def seated_count
    guests.size
  end

  def occupancy_summary
    "#{seated_count} / #{capacity}"
  end

  def over_capacity?
    seated_count > capacity
  end

  private

  def sync_seated_google_wallet_passes
    return unless GoogleWalletSync.auto_sync_enabled?

    Invitation.joins(:guests).where(guests: { table_id: id }).distinct.find_each do |invitation|
      GoogleWalletSync.sync_invitation_safely(invitation)
    end
  end
end
