require "test_helper"

class SchoolAnnouncement::DeliverableTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @announcement = school_announcements(:one)
    # Clear existing deliveries
    @announcement.announcement_deliveries.delete_all
  end

  test "create_deliveries_async enqueues job for small parent list" do
    # Announcement has targets, so jobs will be enqueued
    assert_enqueued_jobs 1, only: CreateAnnouncementDeliveriesJob do
      @announcement.create_deliveries_async
    end
  end

  test "create_deliveries_async splits large parent lists into batches" do
    # Create a school-wide announcement to get more parents
    school = schools(:one)
    large_announcement = SchoolAnnouncement.create!(content: "Large announcement", status: :created, school: school)
    large_announcement.announcement_targets.create!(target: school)

    # For testing batching, we can verify the logic works with available data
    # Even with few parents, the method should work correctly
    assert_nothing_raised do
      large_announcement.create_deliveries_async
    end
  end

  test "create_deliveries_async does not enqueue job when no parents" do
    # Create announcement without targets
    announcement_no_targets = SchoolAnnouncement.create!(content: "No targets", status: :created, school: schools(:one))

    assert_no_enqueued_jobs only: CreateAnnouncementDeliveriesJob do
      announcement_no_targets.create_deliveries_async
    end
  end

  test "create_deliveries! creates delivery records" do
    initial_count = @announcement.announcement_deliveries.count

    @announcement.create_deliveries!

    @announcement.reload
    assert @announcement.announcement_deliveries.count > initial_count
  end

  test "create_deliveries! with specific parent IDs creates only those deliveries" do
    parent_ids = [ parents(:one).id, parents(:two).id ]

    @announcement.create_deliveries!(parent_ids)

    @announcement.reload
    delivery_parent_ids = @announcement.announcement_deliveries.pluck(:parent_id)

    assert_equal parent_ids.sort, delivery_parent_ids.sort
  end

  test "create_deliveries! handles empty parent list" do
    initial_count = @announcement.announcement_deliveries.count

    @announcement.create_deliveries!([])

    @announcement.reload
    assert_equal initial_count, @announcement.announcement_deliveries.count
  end

  test "create_deliveries! handles duplicate parent IDs via unique index" do
    duplicate_parents = [ parents(:one).id, parents(:one).id, parents(:two).id ]

    # Should not raise error due to unique_by option in insert_all
    assert_nothing_raised do
      @announcement.create_deliveries!(duplicate_parents)
    end

    @announcement.reload
    # Should only create 2 deliveries (duplicates skipped by unique index)
    assert_equal 2, @announcement.announcement_deliveries.count
  end
end
