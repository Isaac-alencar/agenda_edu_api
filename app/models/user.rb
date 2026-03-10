class User < ApplicationRecord
  belongs_to :school

  enum :role, %i[ professor coordinator ]
end
