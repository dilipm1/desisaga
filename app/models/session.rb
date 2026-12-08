class Session < ApplicationRecord
  belongs_to :user

  scope :active, -> { where("created_at > ?", Authentication::SESSION_TTL.ago) }
end
