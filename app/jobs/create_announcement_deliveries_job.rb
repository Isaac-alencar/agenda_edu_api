class CreateAnnouncementDeliveriesJob < ApplicationJob
  queue_as :default

  retry_on ActiveRecord::RecordNotFound, wait: 5.seconds, attempts: 3

  # Creates delivery records for an announcement
  # Collects parent IDs from targets and processes them in batches
  # @param announcement_id [Integer] ID of the announcement
  def perform(announcement_id)
    announcement = SchoolAnnouncement.find(announcement_id)
    announcement.create_deliveries!
  end
end
