class CreateAnnouncementDeliveriesJob < ApplicationJob
  queue_as :default

  retry_on ActiveRecord::RecordNotFound, wait: 5.seconds, attempts: 3

  # Creates delivery records for an announcement
  # @param announcement_id [Integer] ID of the announcement
  # @param parent_ids [Array<Integer>, nil] Optional subset of parent IDs to process
  def perform(announcement_id, parent_ids = nil)
    announcement = SchoolAnnouncement.find(announcement_id)
    announcement.create_deliveries!(parent_ids)
  end
end
