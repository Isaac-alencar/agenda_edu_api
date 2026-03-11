class School < ApplicationRecord
  has_many :users
  has_many :klasses
  has_many :students
  has_many :announcements, class_name: "SchoolAnnouncement"
end
