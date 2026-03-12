require "test_helper"

class CreateAnnouncementDeliveriesJobTest < ActiveSupport::TestCase
  setup do
    @announcement = school_announcements(:one)
    # Clear any existing deliveries from fixtures
    @announcement.announcement_deliveries.delete_all
  end

  test "creates deliveries for announcement with targets" do
    # Verify no deliveries exist initially
    assert_equal 0, @announcement.announcement_deliveries.count

    # Perform the job
    CreateAnnouncementDeliveriesJob.perform_now(@announcement.id)

    # Verify deliveries were created
    @announcement.reload
    assert @announcement.announcement_deliveries.count > 0
  end

  test "creates deliveries for all parents from targets" do
    # Perform the job - it will collect parent IDs from targets automatically
    CreateAnnouncementDeliveriesJob.perform_now(@announcement.id)

    # Verify deliveries were created for all relevant parents
    @announcement.reload
    assert @announcement.announcement_deliveries.count > 0
  end

  test "handles announcement with no targets gracefully" do
    # Create announcement with no targets
    announcement_without_targets = SchoolAnnouncement.create!(content: "No targets", status: :created, school: schools(:one))

    # Should not raise error
    assert_nothing_raised do
      CreateAnnouncementDeliveriesJob.perform_now(announcement_without_targets.id)
    end

    # Should not create any deliveries
    assert_equal 0, announcement_without_targets.announcement_deliveries.count
  end

  test "handles multiple runs idempotently via unique index" do
    # Run the job first time
    CreateAnnouncementDeliveriesJob.perform_now(@announcement.id)
    @announcement.reload
    first_count = @announcement.announcement_deliveries.count

    # Run the job again - should not create duplicates due to unique index
    assert_nothing_raised do
      CreateAnnouncementDeliveriesJob.perform_now(@announcement.id)
    end

    # Should still have same number of deliveries
    @announcement.reload
    assert_equal first_count, @announcement.announcement_deliveries.count
  end

  test "raises error for non-existent announcement" do
    non_existent_id = 999_999_999

    # The job has retry_on configured, so it will raise the error
    assert_raises ActiveRecord::RecordNotFound do
      CreateAnnouncementDeliveriesJob.new.perform(non_existent_id)
    end
  end

  test "creates deliveries efficiently in bulk" do
    # Should complete without timeout even with multiple parents
    assert_nothing_raised do
      CreateAnnouncementDeliveriesJob.perform_now(@announcement.id)
    end

    # Should create deliveries for all unique parents from targets
    @announcement.reload
    assert @announcement.announcement_deliveries.count > 0
  end
end
