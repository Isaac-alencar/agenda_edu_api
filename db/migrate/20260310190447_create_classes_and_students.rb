class CreateClassesAndStudents < ActiveRecord::Migration[8.0]
  def change
    create_table :students do |t|
      t.string :name
      t.timestamps
    end

    create_table :klasses do |t|
      t.string :code
      t.timestamps
    end

    # Create a join table to establish the many-to-many relationship between classes and students.
    # `id: false` indicates that the table does not need a primary key of its own
    create_table :students_classes, id: false do |t|
      # creates foreign keys linking the join table to the `assemblies` and `parts` tables
      t.belongs_to :student
      t.belongs_to :class
    end
  end
end
