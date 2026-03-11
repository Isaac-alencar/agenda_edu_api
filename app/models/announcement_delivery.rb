class AnnouncementDelivery < ApplicationRecord
  belongs_to :parent
  belongs_to :school_announcement
end
