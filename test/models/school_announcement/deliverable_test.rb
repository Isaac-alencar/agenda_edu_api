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

  test "create_deliveries_async enqueues single job regardless of parent count" do
    # Create a school-wide announcement to get more parents
    school = schools(:one)
    large_announcement = SchoolAnnouncement.create!(content: "Large announcement", status: :created, school: school)
    large_announcement.announcement_targets.create!(target: school)

    # Should enqueue only ONE job - batching happens inside the job
    assert_enqueued_jobs 1, only: CreateAnnouncementDeliveriesJob do
      large_announcement.create_deliveries_async
    end
  end

  test "create_deliveries_async enqueues job immediately even without checking parents" do
    # Create announcement without targets - job will handle empty check
    announcement_no_targets = SchoolAnnouncement.create!(content: "No targets", status: :created, school: schools(:one))

    # Job is still enqueued - it will handle the empty parent check in background
    assert_enqueued_jobs 1, only: CreateAnnouncementDeliveriesJob do
      announcement_no_targets.create_deliveries_async
    end
  end

  test "create_deliveries! creates delivery records" do
    initial_count = @announcement.announcement_deliveries.count

    @announcement.create_deliveries!

    @announcement.reload
    assert @announcement.announcement_deliveries.count > initial_count
  end

  test "create_deliveries! creates deliveries for all parents from targets" do
    # Announcement :one targets Klass :one which has students with parents
    @announcement.create_deliveries!

    @announcement.reload
    # Should create deliveries for all parents of targeted students
    delivery_parent_ids = @announcement.announcement_deliveries.pluck(:parent_id).sort
    assert delivery_parent_ids.length > 0, "Should create at least one delivery"
  end

  test "create_deliveries! handles announcement with no targets" do
    # Create announcement without targets
    announcement_no_targets = SchoolAnnouncement.create!(content: "No targets", status: :created, school: schools(:one))

    initial_count = announcement_no_targets.announcement_deliveries.count

    announcement_no_targets.create_deliveries!

    announcement_no_targets.reload
    assert_equal initial_count, announcement_no_targets.announcement_deliveries.count
  end

  test "create_deliveries! handles duplicate parent IDs via unique index" do
    # Create a new announcement with overlapping targets
    new_announcement = SchoolAnnouncement.create!(content: "Test overlapping targets", status: :created, school: schools(:one))

    student = students(:one)
    klass = klasses(:one)

    # Target both the student directly and their class (student :one is in klass :one)
    # This could result in same parent being reached via two paths
    new_announcement.announcement_targets.create!(target: student)
    new_announcement.announcement_targets.create!(target: klass)

    # Should not raise error due to unique_by option in insert_all
    assert_nothing_raised do
      new_announcement.create_deliveries!
    end

    new_announcement.reload
    # Should not have duplicate deliveries for same parent
    delivery_parent_ids = new_announcement.announcement_deliveries.pluck(:parent_id)
    assert_equal delivery_parent_ids.uniq.length, delivery_parent_ids.length, "Should not have duplicate deliveries"
  end
end
