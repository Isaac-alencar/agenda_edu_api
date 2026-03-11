class SchoolAnnouncement < ApplicationRecord
  include Deliverable
  include Statistics

  belongs_to :school
  has_many_attached :attachments

  validates :content, presence: true

  enum :status, %i[ created approved read ]
  scope :ordered, -> { order(created_at: :desc) }

  after_commit :schedule_delivery_creation, on: :update, if: :should_create_deliveries?

  private
    def should_create_deliveries?
      saved_change_to_status? && approved? && announcement_targets.exists?
    end

    def schedule_delivery_creation
      create_deliveries_async
    end
end
