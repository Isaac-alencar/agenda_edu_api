require "test_helper"

class SchoolAnnouncementTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @announcement = school_announcements(:one)
  end

  test "after_commit callback enqueues delivery creation when approved" do
    # Ensure announcement is in created status with targets
    @announcement.update!(status: :created)

    # Approval should enqueue job
    assert_enqueued_jobs 1, only: CreateAnnouncementDeliveriesJob do
      @announcement.update!(status: :approved)
    end
  end

  test "after_commit callback does not enqueue when status unchanged" do
    # Update something other than status
    assert_no_enqueued_jobs only: CreateAnnouncementDeliveriesJob do
      @announcement.update!(content: "Updated content")
    end
  end

  test "after_commit callback does not enqueue when changing from approved to read" do
    # First approve (this will enqueue a job)
    perform_enqueued_jobs do
      @announcement.update!(status: :approved)
    end

    # Changing to read should not enqueue new jobs
    assert_no_enqueued_jobs only: CreateAnnouncementDeliveriesJob do
      @announcement.reload.update!(status: :read)
    end
  end

  test "after_commit callback does not enqueue when announcement has no targets" do
    # Create announcement without targets
    announcement_without_targets = SchoolAnnouncement.create!(content: "No targets", status: :created, school: schools(:one))

    # Approval should not enqueue because no targets
    assert_no_enqueued_jobs only: CreateAnnouncementDeliveriesJob do
      announcement_without_targets.update!(status: :approved)
    end
  end

  test "after_commit only triggers on update, not create" do
    # Creating a new announcement with approved status should not trigger callback
    assert_no_enqueued_jobs only: CreateAnnouncementDeliveriesJob do
      SchoolAnnouncement.create!(content: "New approved announcement", status: :approved, school: schools(:one))
    end
  end
end
