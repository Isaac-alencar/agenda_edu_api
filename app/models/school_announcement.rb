class SchoolAnnouncement < ApplicationRecord
  include Deliverable

  belongs_to :school
  has_many_attached :attachments

  validates :content, presence: true

  enum :status, %i[ created approved read ]
  scope :ordered, -> { order(created_at: :desc) }
end
