class AnnouncementTarget < ApplicationRecord
  belongs_to :school_announcement
  belongs_to :target, polymorphic: true
end
