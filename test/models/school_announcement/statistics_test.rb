require "test_helper"

class SchoolAnnouncement::StatisticsTest < ActiveSupport::TestCase
  fixtures :schools, :parents

  setup do
    @school = schools(:one)
    @announcement = @school.announcements.create!(content: "Test", status: :approved)
  end

  test "delivery_statistics returns zeros when no deliveries exist" do
    stats = @announcement.delivery_statistics

    assert_equal 0, stats[:total_recipients]
    assert_equal 0, stats[:read_count]
    assert_equal 0, stats[:unread_count]
    assert_equal 0.0, stats[:read_percentage]
  end

  test "delivery_statistics returns correct counts with all unread deliveries" do
    create_deliveries(5, read: false)

    stats = @announcement.delivery_statistics

    assert_equal 5, stats[:total_recipients]
    assert_equal 0, stats[:read_count]
    assert_equal 5, stats[:unread_count]
    assert_equal 0.0, stats[:read_percentage]
  end

  test "delivery_statistics returns correct counts with all read deliveries" do
    create_deliveries(5, read: true)

    stats = @announcement.delivery_statistics

    assert_equal 5, stats[:total_recipients]
    assert_equal 5, stats[:read_count]
    assert_equal 0, stats[:unread_count]
    assert_equal 100.0, stats[:read_percentage]
  end

  test "delivery_statistics returns correct counts with mixed read/unread deliveries" do
    create_deliveries(3, read: true)
    create_deliveries(7, read: false)

    stats = @announcement.delivery_statistics

    assert_equal 10, stats[:total_recipients]
    assert_equal 3, stats[:read_count]
    assert_equal 7, stats[:unread_count]
    assert_equal 30.0, stats[:read_percentage]
  end

  test "delivery_statistics calculates percentage correctly with decimals" do
    create_deliveries(2, read: true)
    create_deliveries(1, read: false)

    stats = @announcement.delivery_statistics

    assert_equal 3, stats[:total_recipients]
    assert_equal 2, stats[:read_count]
    assert_equal 1, stats[:unread_count]
    assert_equal 66.67, stats[:read_percentage]
  end

  test "delivery_statistics returns correct counts with large dataset" do
    create_deliveries(75, read: true)
    create_deliveries(25, read: false)

    stats = @announcement.delivery_statistics

    assert_equal 100, stats[:total_recipients]
    assert_equal 75, stats[:read_count]
    assert_equal 25, stats[:unread_count]
    assert_equal 75.0, stats[:read_percentage]
  end

  test "delivery_statistics updates when deliveries are marked as read" do
    deliveries = create_deliveries(5, read: false)

    initial_stats = @announcement.delivery_statistics
    assert_equal 0, initial_stats[:read_count]
    assert_equal 5, initial_stats[:unread_count]

    # Mark 2 as read
    deliveries.first(2).each(&:mark_as_read!)

    updated_stats = @announcement.delivery_statistics
    assert_equal 2, updated_stats[:read_count]
    assert_equal 3, updated_stats[:unread_count]
    assert_equal 40.0, updated_stats[:read_percentage]
  end

  private
    def create_deliveries(count, read: false)
      deliveries = count.times.map do |i|
        parent = Parent.create!(name: "Parent#{i}")
        delivery = @announcement.announcement_deliveries.create!(parent: parent)
        delivery.mark_as_read! if read
        delivery
      end

      @announcement.reload
      deliveries
    end
end
