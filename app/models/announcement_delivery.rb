class AnnouncementDelivery < ApplicationRecord
  belongs_to :parent
  belongs_to :school_announcement

  # Ensure one delivery per parent per announcement (already enforced by DB unique index)
  validates :parent_id, uniqueness: { scope: :school_announcement_id }

  # Scopes for filtering by read status
  scope :read, -> { where.not(read_at: nil) }
  scope :unread, -> { where(read_at: nil) }
  scope :ordered, -> { order(created_at: :desc) }

  # Check if delivery has been read
  def read?
    read_at.present?
  end

  # Mark delivery as read
  def mark_as_read!
    update!(read_at: Time.current) unless read?
  end
end
