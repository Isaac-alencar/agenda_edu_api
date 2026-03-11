require "test_helper"

class Api::V1::Schools::Announcements::ApprovalsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  fixtures :schools, :klasses, :students, :parents

  setup do
    @school = schools(:one)
  end

  test "approve creates deliveries for all targeted parents" do
    # Setup: Create announcement with klass target
    klass = klasses(:one)
    announcement = @school.announcements.create!(content: "Test announcement", status: :created)
    announcement.announcement_targets.create!(target: klass)

    assert_equal "created", announcement.status
    assert_equal 0, announcement.announcement_deliveries.count

    # Act: Approve announcement (klass :one has 2 students with 3 unique parents total)
    # Deliveries are created asynchronously, so we need to perform enqueued jobs
    assert_difference("AnnouncementDelivery.count", 3) do
      perform_enqueued_jobs do
        post api_v1_school_announcement_approve_url(@school, announcement), as: :json
      end
    end

    # Assert
    announcement.reload

    assert_response :ok
    assert_equal "approved", announcement.status
    assert_equal 3, announcement.announcement_deliveries.count
  end

  test "approve creates unique delivery per parent" do
    # Setup: Student with multiple parents gets only one delivery per parent
    student = students(:one)
    parent_one = parents(:one)
    parent_two = parents(:two)

    announcement = @school.announcements.create!(content: "Test announcement", status: :created)
    announcement.announcement_targets.create!(target: student)

    # Act: Perform enqueued jobs to execute delivery creation
    perform_enqueued_jobs do
      post api_v1_school_announcement_approve_url(@school, announcement), as: :json
    end

    # Assert
    announcement.reload
    parent_ids = announcement.announcement_deliveries.pluck(:parent_id).sort

    assert_response :ok
    assert_equal "approved", announcement.status
    assert_equal 2, announcement.announcement_deliveries.count
    assert_equal [ parent_one.id, parent_two.id ].sort, parent_ids
  end

  test "approve only works once" do
    # Setup
    klass = klasses(:one)
    announcement = @school.announcements.create!(content: "Test announcement", status: :created)
    announcement.announcement_targets.create!(target: klass)

    # First approval (with background job execution)
    perform_enqueued_jobs do
      post api_v1_school_announcement_approve_url(@school, announcement), as: :json
    end
    assert_response :ok

    initial_delivery_count = announcement.reload.announcement_deliveries.count

    # Attempt second approval (should fail)
    assert_no_difference("AnnouncementDelivery.count") do
      post api_v1_school_announcement_approve_url(@school, announcement), as: :json
    end

    json = JSON.parse(response.body)
    assert_response :unprocessable_entity
    assert_includes json["errors"].first, "already been approved"

    assert_equal initial_delivery_count, announcement.reload.announcement_deliveries.count
  end

  test "cannot approve announcement without targets" do
    # Setup: Announcement without targets
    announcement = @school.announcements.create!(content: "Test announcement", status: :created)

    # Act
    assert_no_difference("AnnouncementDelivery.count") do
      post api_v1_school_announcement_approve_url(@school, announcement), as: :json
    end

    # Assert
    announcement.reload
    json = JSON.parse(response.body)

    assert_response :unprocessable_entity
    assert_includes json["errors"].first, "without targets"

    assert_equal "created", announcement.status
    assert_equal 0, announcement.announcement_deliveries.count
  end

  test "approve returns 404 for announcement from different school" do
    other_school = schools(:two)
    announcement = other_school.announcements.create!(content: "Other school announcement", status: :created)

    post api_v1_school_announcement_approve_url(@school, announcement), as: :json

    assert_response :not_found
  end

  test "approve returns 404 for non-existent announcement" do
    post api_v1_school_announcement_approve_url(@school, announcement_id: 99999), as: :json

    assert_response :not_found
  end
end
