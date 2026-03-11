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

  test "creates deliveries for specific parent IDs when batch is provided" do
    parent_ids = [ parents(:one).id, parents(:two).id ]

    # Perform the job with specific parent IDs
    CreateAnnouncementDeliveriesJob.perform_now(@announcement.id, parent_ids)

    # Verify only specified parents received deliveries
    @announcement.reload
    delivery_parent_ids = @announcement.announcement_deliveries.pluck(:parent_id)

    assert_equal parent_ids.sort, delivery_parent_ids.sort
  end

  test "handles announcement with no targets gracefully" do
    # Create announcement with no targets
    announcement_without_targets = SchoolAnnouncement.create!(
      content: "No targets",
      status: :created,
      school: schools(:one)
    )

    # Should not raise error
    assert_nothing_raised do
      CreateAnnouncementDeliveriesJob.perform_now(announcement_without_targets.id)
    end

    # Should not create any deliveries
    assert_equal 0, announcement_without_targets.announcement_deliveries.count
  end

  test "handles empty parent IDs batch gracefully" do
    initial_count = @announcement.announcement_deliveries.count

    # Should not raise error with empty array
    assert_nothing_raised do
      CreateAnnouncementDeliveriesJob.perform_now(@announcement.id, [])
    end

    # Should not create any new deliveries
    @announcement.reload
    assert_equal initial_count, @announcement.announcement_deliveries.count
  end

  test "raises error for non-existent announcement" do
    non_existent_id = 999_999_999

    # The job has retry_on configured, so it will raise the error
    assert_raises ActiveRecord::RecordNotFound do
      CreateAnnouncementDeliveriesJob.new.perform(non_existent_id)
    end
  end

  test "prevents duplicate deliveries due to unique index" do
    parent_id = parents(:one).id

    # First creation should succeed
    CreateAnnouncementDeliveriesJob.perform_now(@announcement.id, [ parent_id ])
    @announcement.reload
    assert_equal 1, @announcement.announcement_deliveries.where(parent_id: parent_id).count

    # Second creation with same parent should not create duplicate
    # insert_all with unique_by will skip duplicates
    CreateAnnouncementDeliveriesJob.perform_now(@announcement.id, [ parent_id ])
    @announcement.reload
    assert_equal 1, @announcement.announcement_deliveries.where(parent_id: parent_id).count
  end

  test "processes batches with multiple unique parents" do
    # Create batches with three different parents
    parent_ids = [ parents(:one).id, parents(:two).id, parents(:maria).id ]

    # Should complete without timeout
    assert_nothing_raised do
      CreateAnnouncementDeliveriesJob.perform_now(@announcement.id, parent_ids)
    end

    # Should create deliveries for all unique parents
    @announcement.reload
    assert_equal 3, @announcement.announcement_deliveries.count
  end
end
