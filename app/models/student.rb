class Student < ApplicationRecord
  belongs_to :school
  has_and_belongs_to_many :parents, join_table: :students_parents, foreign_key: :student_id, association_foreign_key: :parents_id
  has_and_belongs_to_many :klasses, join_table: :students_classes, foreign_key: :student_id, association_foreign_key: :class_id
end
