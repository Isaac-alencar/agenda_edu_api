require "test_helper"

class AnnouncementDeliveryTest < ActiveSupport::TestCase
  fixtures :schools, :parents

  setup do
    @school = schools(:one)
    @parent = parents(:one)
    @announcement = @school.announcements.create!(content: "Test", status: :approved)
    @delivery = @announcement.announcement_deliveries.create!(parent: @parent)
  end

  test "new delivery is unread by default" do
    assert_nil @delivery.read_at
    assert_not @delivery.read?
  end

  test "mark_as_read! sets read_at timestamp" do
    freeze_time do
      @delivery.mark_as_read!

      assert_equal Time.current, @delivery.read_at
      assert @delivery.read?
    end
  end

  test "mark_as_read! is idempotent" do
    @delivery.mark_as_read!
    first_timestamp = @delivery.read_at

    travel 1.minute do
      @delivery.mark_as_read!

      # Timestamp should not change on subsequent calls
      assert_equal first_timestamp, @delivery.read_at
    end
  end

  test "read scope returns only read deliveries" do
    unread_delivery = @announcement.announcement_deliveries.create!(parent: parents(:two))
    @delivery.mark_as_read!

    read_deliveries = @announcement.announcement_deliveries.read

    assert_includes read_deliveries, @delivery
    assert_not_includes read_deliveries, unread_delivery
  end

  test "unread scope returns only unread deliveries" do
    unread_delivery = @announcement.announcement_deliveries.create!(parent: parents(:two))
    @delivery.mark_as_read!

    unread_deliveries = @announcement.announcement_deliveries.unread

    assert_includes unread_deliveries, unread_delivery
    assert_not_includes unread_deliveries, @delivery
  end

  test "validates uniqueness of parent_id scoped to announcement" do
    duplicate = @announcement.announcement_deliveries.build(parent: @parent)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:parent_id], "has already been taken"
  end

  test "allows same parent for different announcements" do
    other_announcement = @school.announcements.create!(content: "Other", status: :approved)
    other_delivery = other_announcement.announcement_deliveries.build(parent: @parent)

    assert other_delivery.valid?
  end
end
