class SchoolAnnouncement < ApplicationRecord
  belongs_to :school
  has_many :announcement_targets, dependent: :destroy
  has_many :announcement_deliveries, dependent: :destroy
  has_many_attached :attachments

  scope :ordered, -> { order(created_at: :desc) }

  validates :content, presence: true

  enum :status, %i[ created approved read ]
end
