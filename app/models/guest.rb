class Guest < ApplicationRecord
  belongs_to :invitation
  belongs_to :table, optional: true

  after_commit :sync_google_wallet_pass, if: :wallet_relevant_change?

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

  private

  def wallet_relevant_change?
    destroyed? || previously_new_record? || saved_change_to_full_name? || saved_change_to_attending? || saved_change_to_table_id?
  end

  def sync_google_wallet_pass
    return unless GoogleWalletSync.auto_sync_enabled? && invitation.present?

    notify = !destroyed? && saved_change_to_table_id? && table_id.present?
    GoogleWalletSync.sync_invitation_safely(invitation, notify: notify)
  end
end
