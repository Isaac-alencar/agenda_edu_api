class AddForeignKeysToJoinTables < ActiveRecord::Migration[8.0]
  def change
    # Add foreign keys for students_classes join table
    add_foreign_key "students_classes", "students", on_delete: :cascade
    add_foreign_key "students_classes", "klasses", column: "class_id", on_delete: :cascade

    # Add foreign keys for students_parents join table
    add_foreign_key "students_parents", "students", on_delete: :cascade
    add_foreign_key "students_parents", "parents", column: "parents_id", on_delete: :cascade
  end
end
