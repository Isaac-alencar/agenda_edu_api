require "test_helper"

class LargeScaleAnnouncementDeliveryTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @school = schools(:one)
    @announcement = @school.announcements.create!(content: "Test", status: :created)
  end

  # Test actual database operations with small datasets
  test "bulk insert handles deliveries efficiently" do
    # Create students with parents
    students = create_students_with_parents(100)

    # Target all students
    students.each { |student| @announcement.announcement_targets.create!(target: student) }

    start_time = Time.current
    @announcement.create_deliveries!
    elapsed_time = Time.current - start_time

    # Should be very fast
    assert elapsed_time < 2.0, "Bulk insert took #{elapsed_time}s"
    assert @announcement.announcement_deliveries.count > 0
  end

  test "handles overlapping targets gracefully with unique constraint" do
    # Create a student and their class (could result in same parent via both paths)
    student = students(:one)
    klass = student.klasses.first

    # Target both the student directly and their class
    @announcement.announcement_targets.create!(target: student)
    @announcement.announcement_targets.create!(target: klass) if klass

    # Should not raise error even if same parent is reached via multiple paths
    assert_nothing_raised do
      @announcement.create_deliveries!
    end

    # Should not have duplicate deliveries for same parent
    delivery_parent_ids = @announcement.announcement_deliveries.pluck(:parent_id)
    assert_equal delivery_parent_ids.uniq.length, delivery_parent_ids.length
  end

  test "async delivery creation doesn't block" do
    @announcement.announcement_targets.create!(target: @school)

    # Measure time to enqueue (should not execute)
    start_time = Time.current
    @announcement.update!(status: :approved)
    elapsed_time = Time.current - start_time

    # Should be instant (job is async)
    assert elapsed_time < 1.0, "Approval took #{elapsed_time}s (should be instant)"
    assert_equal "approved", @announcement.status

    # Job enqueued but deliveries not yet created
    assert_equal 0, @announcement.announcement_deliveries.count
    assert_enqueued_jobs 1, only: CreateAnnouncementDeliveriesJob
  end

  test "job retry doesn't create duplicate deliveries" do
    # Set up targets
    @announcement.announcement_targets.create!(target: @school)

    # First execution
    @announcement.create_deliveries!
    first_count = @announcement.announcement_deliveries.count
    assert first_count > 0, "Should create deliveries"

    # Retry (simulate job retry)
    assert_nothing_raised do
      @announcement.create_deliveries!
    end

    # Should still have same count (no duplicates due to unique_by)
    @announcement.reload
    assert_equal first_count, @announcement.announcement_deliveries.count
  end

  test "multiple announcements can be approved concurrently" do
    announcements = 3.times.map do |i|
      ann = @school.announcements.create!(content: "Ann #{i}", status: :created)
      ann.announcement_targets.create!(target: @school)
      ann
    end

    # Approve all (should enqueue 3 jobs)
    assert_enqueued_jobs 3, only: CreateAnnouncementDeliveriesJob do
      announcements.each { |ann| ann.update!(status: :approved) }
    end
  end

  test "unique constraint prevents duplicate deliveries" do
    # Set up targets
    @announcement.announcement_targets.create!(target: @school)

    # Create deliveries twice
    @announcement.create_deliveries!
    first_count = @announcement.announcement_deliveries.count

    @announcement.create_deliveries!

    # Should still have same count (duplicates prevented by unique_by)
    assert_equal first_count, @announcement.announcement_deliveries.count
  end

  private

  def create_students_with_parents(count)
    count.times.map do |i|
      parent = Parent.create!(name: "TestParent#{i}")
      student = Student.create!(name: "TestStudent#{i}", school: @school)
      student.parents << parent
      student
    end
  end
end
