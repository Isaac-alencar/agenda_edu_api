class CreateAnnouncementTargets < ActiveRecord::Migration[8.0]
  def change
    create_table :announcement_targets do |t|
      t.references :school_announcement, null: false, foreign_key: true
      t.references :target, polymorphic: true, null: false

      t.timestamps
    end

    add_index :announcement_targets, [ :school_announcement_id, :target_type, :target_id ], name: "index_announcement_targets_uniqueness", unique: true
  end
end
