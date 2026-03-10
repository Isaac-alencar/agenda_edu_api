# Using a different syntax for Class because it's a Ruby keyword
class Klass < ApplicationRecord
  belongs_to :school
  has_and_belongs_to_many :students
end
