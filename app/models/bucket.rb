class Bucket < ApplicationRecord
  belongs_to :bucketable, polymorphic: true, optional: true
  has_many :recordings, dependent: :destroy

  normalizes :name, with: ->(n) { n.to_s.strip }

  validates :name, presence: true, uniqueness: true
end
