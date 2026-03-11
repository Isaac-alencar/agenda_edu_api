# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_03_10_223812) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "announcement_deliveries", force: :cascade do |t|
    t.bigint "parent_id", null: false
    t.bigint "school_announcement_id", null: false
    t.datetime "read_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["parent_id"], name: "index_announcement_deliveries_on_parent_id"
    t.index ["school_announcement_id", "parent_id"], name: "idx_on_school_announcement_id_parent_id_837e83153b", unique: true
    t.index ["school_announcement_id"], name: "index_announcement_deliveries_on_school_announcement_id"
  end

  create_table "announcement_targets", force: :cascade do |t|
    t.bigint "school_announcement_id", null: false
    t.string "target_type", null: false
    t.bigint "target_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_announcement_id", "target_type", "target_id"], name: "index_announcement_targets_uniqueness", unique: true
    t.index ["school_announcement_id"], name: "index_announcement_targets_on_school_announcement_id"
    t.index ["target_type", "target_id"], name: "index_announcement_targets_on_target"
  end

  create_table "klasses", force: :cascade do |t|
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "school_id", null: false
    t.index ["school_id"], name: "index_klasses_on_school_id"
  end

  create_table "parents", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "school_announcements", force: :cascade do |t|
    t.text "content"
    t.integer "status", default: 0, null: false
    t.bigint "school_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id"], name: "index_school_announcements_on_school_id"
  end

  create_table "schools", force: :cascade do |t|
    t.string "name", default: "", null: false
    t.integer "registration_number", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["registration_number"], name: "index_schools_on_registration_number", unique: true
  end

  create_table "students", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "school_id", null: false
    t.index ["school_id"], name: "index_students_on_school_id"
  end

  create_table "students_classes", id: false, force: :cascade do |t|
    t.bigint "student_id"
    t.bigint "class_id"
    t.index ["class_id"], name: "index_students_classes_on_class_id"
    t.index ["student_id"], name: "index_students_classes_on_student_id"
  end

  create_table "students_parents", id: false, force: :cascade do |t|
    t.bigint "student_id"
    t.bigint "parents_id"
    t.index ["parents_id"], name: "index_students_parents_on_parents_id"
    t.index ["student_id"], name: "index_students_parents_on_student_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name"
    t.integer "role"
    t.bigint "school_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["school_id"], name: "index_users_on_school_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "announcement_deliveries", "parents"
  add_foreign_key "announcement_deliveries", "school_announcements"
  add_foreign_key "announcement_targets", "school_announcements"
  add_foreign_key "klasses", "schools"
  add_foreign_key "school_announcements", "schools"
  add_foreign_key "students", "schools"
  add_foreign_key "students_classes", "klasses", column: "class_id", on_delete: :cascade
  add_foreign_key "students_classes", "students", on_delete: :cascade
  add_foreign_key "students_parents", "parents", column: "parents_id", on_delete: :cascade
  add_foreign_key "students_parents", "students", on_delete: :cascade
  add_foreign_key "users", "schools"
end
