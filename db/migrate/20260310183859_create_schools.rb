class CreateSchools < ActiveRecord::Migration[8.0]
  def up
    create_table :schools do |t|
      t.string :name, null: false, default: ""
      t.integer :registration_number, null: false, default: 0

      t.timestamps
    end

    add_index :schools, :registration_number, unique: true
  end

  def down
    drop_table :schools
  end
end
