class Parent < ApplicationRecord
  has_many :announcement_deliveries, dependent: :destroy
  has_many :school_announcements, through: :announcement_deliveries

  has_and_belongs_to_many :students, join_table: :students_parents, foreign_key: :parents_id, association_foreign_key: :student_id
end
