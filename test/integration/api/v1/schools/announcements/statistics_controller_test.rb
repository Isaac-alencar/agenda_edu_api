require "test_helper"

class Api::V1::Schools::Announcements::StatisticsControllerTest < ActionDispatch::IntegrationTest
  fixtures :schools, :parents

  setup do
    @school = schools(:one)
    @announcement = @school.announcements.create!(content: "Test announcement", status: :approved)
  end

  test "show returns statistics for announcement with no deliveries" do
    get api_v1_school_announcement_statistics_url(@school, @announcement), as: :json

    json = JSON.parse(response.body)
    assert_response :ok
    assert_equal 0, json["total_recipients"]
    assert_equal 0, json["read_count"]
    assert_equal 0, json["unread_count"]
    assert_equal 0.0, json["read_percentage"]
  end

  test "show returns statistics for announcement with all unread deliveries" do
    create_deliveries(5, read: false)

    get api_v1_school_announcement_statistics_url(@school, @announcement), as: :json

    json = JSON.parse(response.body)
    assert_response :ok
    assert_equal 5, json["total_recipients"]
    assert_equal 0, json["read_count"]
    assert_equal 5, json["unread_count"]
    assert_equal 0.0, json["read_percentage"]
  end

  test "show returns statistics for announcement with all read deliveries" do
    create_deliveries(5, read: true)

    get api_v1_school_announcement_statistics_url(@school, @announcement), as: :json

    json = JSON.parse(response.body)
    assert_response :ok
    assert_equal 5, json["total_recipients"]
    assert_equal 5, json["read_count"]
    assert_equal 0, json["unread_count"]
    assert_equal 100.0, json["read_percentage"]
  end

  test "show returns statistics for announcement with mixed read/unread deliveries" do
    deliveries = create_deliveries(10, read: false)
    deliveries.first(3).each(&:mark_as_read!)

    get api_v1_school_announcement_statistics_url(@school, @announcement), as: :json

    json = JSON.parse(response.body)
    assert_response :ok
    assert_equal 10, json["total_recipients"]
    assert_equal 3, json["read_count"]
    assert_equal 7, json["unread_count"]
    assert_equal 30.0, json["read_percentage"]
  end

  test "show returns 404 for non-existent school" do
    get api_v1_school_announcement_statistics_url(school_id: 99999, announcement_id: @announcement.id), as: :json

    assert_response :not_found
  end

  test "show returns 404 for non-existent announcement" do
    get api_v1_school_announcement_statistics_url(@school, announcement_id: 99999), as: :json

    assert_response :not_found
  end

  test "show returns 404 for announcement from different school" do
    other_school = schools(:two)
    other_announcement = other_school.announcements.create!(content: "Other", status: :approved)

    get api_v1_school_announcement_statistics_url(@school, other_announcement), as: :json

    assert_response :not_found
  end

  test "show calculates percentage with two decimal places" do
    deliveries = create_deliveries(3, read: false)
    deliveries.first(2).each(&:mark_as_read!)

    get api_v1_school_announcement_statistics_url(@school, @announcement), as: :json

    json = JSON.parse(response.body)
    assert_response :ok
    assert_equal 66.67, json["read_percentage"]
  end

  private
    def create_deliveries(count, read: false)
      deliveries = count.times.map do |i|
        parent = Parent.create!(name: "StatParent#{i}")
        delivery = @announcement.announcement_deliveries.create!(parent: parent)
        delivery.mark_as_read! if read
        delivery
      end

      @announcement.reload
      deliveries
    end
end
