require "test_helper"

class Api::V1::Schools::AnnouncementsControllerTest < ActionDispatch::IntegrationTest
  fixtures :schools, :school_announcements, :klasses, :students

  setup do
    @school = schools(:one)
    @announcement = school_announcements(:one)
  end

  test "index returns announcements for school ordered by creation" do
    get api_v1_school_announcements_url(@school), as: :json

    assert_response :success
    json = JSON.parse(response.body)

    assert_equal 2, json.length
    assert_equal "Second announcement content", json.first["content"]
  end

  test "show returns announcement" do
    get api_v1_school_announcement_url(@school, @announcement), as: :json

    assert_response :success
    json = JSON.parse(response.body)
    assert_equal @announcement.content, json["content"]
    assert_equal @announcement.status, json["status"]
  end

  test "show returns 404 for announcement from different school" do
    other_announcement = school_announcements(:three)
    get api_v1_school_announcement_url(@school, other_announcement), as: :json

    assert_response :not_found
  end

  test "update changes announcement" do
    patch api_v1_school_announcement_url(@school, @announcement),
          params: { announcement: { content: "Updated content" } },
          as: :json

    assert_response :success
    assert_equal "Updated content", @announcement.reload.content
  end

  test "update returns errors for invalid data" do
    patch api_v1_school_announcement_url(@school, @announcement), params: { announcement: { content: nil } }, as: :json

    assert_response :unprocessable_entity
    json = JSON.parse(response.body)
    assert json["errors"].present?
  end

  test "destroy removes announcement" do
    assert_difference("SchoolAnnouncement.count", -1) do
      delete api_v1_school_announcement_url(@school, @announcement), as: :json
    end

    assert_response :no_content
  end

  test "create announcement targeting entire school" do
    assert_difference("SchoolAnnouncement.count", 1) do
      assert_difference("AnnouncementTarget.count", 1) do
        post api_v1_school_announcements_url(@school),
             params: { announcement: { content: "New announcement" }, target_school: true }, as: :json
      end
    end

    json = JSON.parse(response.body)
    announcement = SchoolAnnouncement.last

    assert_response :created
    assert_equal "New announcement", json["content"]
    assert_equal "School", announcement.announcement_targets.first.target_type
    assert_equal @school.id, announcement.announcement_targets.first.target_id
  end

  test "create announcement targeting specific klasses" do
    klass_one = klasses(:one)
    klass_two = klasses(:two)

    assert_difference("SchoolAnnouncement.count", 1) do
      assert_difference("AnnouncementTarget.count", 2) do
        post api_v1_school_announcements_url(@school),
             params: { announcement: { content: "Class announcement" }, target_klass_ids: [ klass_one.id, klass_two.id ] },
             as: :json
      end
    end

    announcement = SchoolAnnouncement.last

    assert_response :created
    assert_equal [ "Klass" ], announcement.announcement_targets.pluck(:target_type).uniq
  end

  test "create announcement targeting specific students" do
    student_one = students(:one)
    student_two = students(:two)

    assert_difference("SchoolAnnouncement.count", 1) do
      assert_difference("AnnouncementTarget.count", 2) do
        post api_v1_school_announcements_url(@school),
             params: { announcement: { content: "Student announcement" }, target_student_ids: [ student_one.id, student_two.id ] },
             as: :json
      end
    end

    announcement = SchoolAnnouncement.last

    assert_response :created
    assert_equal [ "Student" ], announcement.announcement_targets.pluck(:target_type).uniq
  end

  test "create announcement with attachments" do
    file = fixture_file_upload("test.txt", "text/plain")

    assert_difference("SchoolAnnouncement.count", 1) do
      post api_v1_school_announcements_url(@school),
           params: { announcement: { content: "Announcement with attachment" }, target_school: true, attachments: [ file ] }
    end

    announcement = SchoolAnnouncement.last

    assert_response :created
    assert_equal 1, announcement.attachments.count
    assert_equal "test.txt", announcement.attachments.first.filename.to_s
  end

  test "create announcement returns errors for invalid data" do
    assert_no_difference("SchoolAnnouncement.count") do
      post api_v1_school_announcements_url(@school), params: { announcement: { content: nil }, target_school: true }, as: :json
    end

    json = JSON.parse(response.body)

    assert json["errors"].present?
    assert_response :unprocessable_entity
  end

  test "create announcement requires at least one target" do
    assert_no_difference("SchoolAnnouncement.count") do
      post api_v1_school_announcements_url(@school), params: { announcement: { content: "No target" } }, as: :json
    end

    json = JSON.parse(response.body)

    assert json["errors"].present?
    assert_response :unprocessable_entity
  end
end
