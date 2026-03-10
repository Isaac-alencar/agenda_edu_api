class CreateStudentsParents < ActiveRecord::Migration[8.0]
  def change
    # Create a join table to establish the many-to-many relationship between parents and students.
    # `id: false` indicates that the table does not need a primary key of its own
    create_table :students_parents, id: false do |t|
      # creates foreign keys linking the join table to the `assemblies` and `parts` tables
      t.belongs_to :student
      t.belongs_to :parents
    end
  end
end
