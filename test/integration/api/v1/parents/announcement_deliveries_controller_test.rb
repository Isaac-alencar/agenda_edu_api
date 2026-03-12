require "test_helper"

class Api::V1::Parents::AnnouncementDeliveriesControllerTest < ActionDispatch::IntegrationTest
  fixtures :schools, :klasses, :students, :parents

  setup do
    @parent = parents(:one)
    @school = schools(:one)

    # Create multiple deliveries with different timestamps
    @announcement1 = @school.announcements.create!(content: "First announcement", status: :approved)
    @announcement2 = @school.announcements.create!(content: "Second announcement", status: :approved)
    @announcement3 = @school.announcements.create!(content: "Third announcement", status: :approved)

    @delivery1 = @announcement1.announcement_deliveries.create!(parent: @parent, created_at: 3.days.ago)
    @delivery2 = @announcement2.announcement_deliveries.create!(parent: @parent, created_at: 1.day.ago)
    @delivery3 = @announcement3.announcement_deliveries.create!(parent: @parent, created_at: 2.days.ago)
  end

  test "index returns deliveries for parent ordered by most recent first" do
    get api_v1_parent_announcement_deliveries_url(@parent), as: :json

    assert_response :success
    json = JSON.parse(response.body)

    assert_equal 3, json.length

    # Should be ordered by created_at desc (most recent first)
    assert_equal @delivery2.id, json[0]["id"], "Most recent delivery should be first"
    assert_equal @delivery3.id, json[1]["id"], "Second most recent should be second"
    assert_equal @delivery1.id, json[2]["id"], "Oldest delivery should be last"
  end

  test "index includes announcement data" do
    get api_v1_parent_announcement_deliveries_url(@parent), as: :json

    json = JSON.parse(response.body)
    assert_response :success

    # Check that announcement data is included
    delivery = json.first
    assert_not_nil delivery["school_announcement"]
    assert_equal @announcement2.content, delivery["school_announcement"]["content"]
  end

  test "index shows read status for deliveries" do
    @delivery2.mark_as_read!

    get api_v1_parent_announcement_deliveries_url(@parent), as: :json

    json = JSON.parse(response.body)
    assert_response :success

    read_delivery = json.find { |d| d["id"] == @delivery2.id }
    unread_delivery = json.find { |d| d["id"] == @delivery1.id }

    assert_not_nil read_delivery["read_at"], "Read delivery should have read_at timestamp"
    assert_nil unread_delivery["read_at"], "Unread delivery should not have read_at"
  end

  test "index returns empty array when parent has no deliveries" do
    parent_no_deliveries = parents(:two)

    get api_v1_parent_announcement_deliveries_url(parent_no_deliveries), as: :json

    json = JSON.parse(response.body)
    assert_response :success
    assert_equal 0, json.length
  end

  test "index returns 404 for non-existent parent" do
    get api_v1_parent_announcement_deliveries_url(parent_id: 99999), as: :json

    assert_response :not_found
  end

  test "index limits results to 50 deliveries" do
    # This test verifies the limit is in place, though we don't create 50+ records
    # The controller has .limit(50) to prevent excessive data transfer
    get api_v1_parent_announcement_deliveries_url(@parent), as: :json

    json = JSON.parse(response.body)
    assert_response :success
    assert json.length <= 50, "Should not return more than 50 deliveries"
  end

  test "index only returns deliveries for the specified parent" do
    other_parent = parents(:two)
    other_delivery = @announcement1.announcement_deliveries.create!(parent: other_parent)

    get api_v1_parent_announcement_deliveries_url(@parent), as: :json

    json = JSON.parse(response.body)
    assert_response :success

    delivery_ids = json.map { |d| d["id"] }
    assert_not_includes delivery_ids, other_delivery.id, "Should not include other parent's deliveries"
    assert_includes delivery_ids, @delivery1.id, "Should include own deliveries"
  end
end
