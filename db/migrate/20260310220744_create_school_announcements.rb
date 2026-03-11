class CreateSchoolAnnouncements < ActiveRecord::Migration[8.0]
  def change
    create_table :school_announcements do |t|
      t.text :content
      t.integer :status, null: false, default: 0
      t.references :school, null: false, foreign_key: true

      t.timestamps
    end
  end
end
