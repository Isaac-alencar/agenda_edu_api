class CreateAnnouncementDeliveries < ActiveRecord::Migration[8.0]
  def change
    create_table :announcement_deliveries do |t|
      t.references :parent, null: false, foreign_key: true
      t.references :school_announcement, null: false, foreign_key: true

      t.datetime :read_at

      t.timestamps
    end

    add_index :announcement_deliveries, [ :school_announcement_id, :parent_id ], unique: true
  end
end
