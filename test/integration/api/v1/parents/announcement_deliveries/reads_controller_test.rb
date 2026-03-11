require "test_helper"

class Api::V1::Parents::AnnouncementDeliveries::ReadsControllerTest < ActionDispatch::IntegrationTest
  fixtures :schools, :klasses, :students, :parents

  setup do
    @parent = parents(:one)
    @school = schools(:one)
    @announcement = @school.announcements.create!(content: "Test announcement", status: :approved)
    @delivery = @announcement.announcement_deliveries.create!(parent: @parent)
  end

  test "mark_as_read marks delivery as read and records timestamp" do
    assert_nil @delivery.read_at
    assert_not @delivery.read?

    freeze_time do
      post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, @delivery), as: :json

      @delivery.reload

      assert_response :ok
      assert @delivery.read?
      assert_equal Time.current, @delivery.read_at
    end
  end

  test "mark_as_read returns delivery in response" do
    post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, @delivery), as: :json

    json = JSON.parse(response.body)
    assert_response :ok
    assert_equal @delivery.id, json["id"]
    assert_not_nil json["read_at"]
  end

  test "mark_as_read fails when already read" do
    @delivery.mark_as_read!
    initial_read_at = @delivery.read_at

    post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, @delivery), as: :json

    json = JSON.parse(response.body)
    assert_response :unprocessable_entity
    assert_includes json["errors"].first, "already been read"

    # Timestamp should not change
    @delivery.reload
    assert_equal initial_read_at, @delivery.read_at
  end

  test "mark_as_read returns 404 for non-existent parent" do
    post api_v1_parent_announcement_delivery_mark_as_read_url(parent_id: 99999, announcement_delivery_id: @delivery.id), as: :json

    assert_response :not_found
  end

  test "mark_as_read returns 404 for non-existent delivery" do
    post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, announcement_delivery_id: 99999), as: :json

    assert_response :not_found
  end

  test "mark_as_read returns 404 for delivery belonging to different parent" do
    other_parent = parents(:two)
    other_delivery = @announcement.announcement_deliveries.create!(parent: other_parent)

    post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, other_delivery), as: :json

    assert_response :not_found
  end

  test "mark_as_read is idempotent when called by background job retry" do
    # First call
    post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, @delivery), as: :json
    assert_response :ok

    first_read_at = @delivery.reload.read_at

    # Simulate retry - should fail gracefully
    travel 1.minute do
      post api_v1_parent_announcement_delivery_mark_as_read_url(@parent, @delivery), as: :json
      assert_response :unprocessable_entity

      # Timestamp should not change
      @delivery.reload
      assert_equal first_read_at, @delivery.read_at
    end
  end
end
