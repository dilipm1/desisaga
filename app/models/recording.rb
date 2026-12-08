class Recording < ApplicationRecord
  STATUSES = %w[ active archived trashed ].freeze

  belongs_to :bucket
  belongs_to :creator, class_name: "User", optional: true
  belongs_to :parent, class_name: "Recording", optional: true
  has_many :children, class_name: "Recording", foreign_key: :parent_id, dependent: :nullify

  delegated_type :recordable, types: %w[ ProductRecordable ]

  validates :status, inclusion: { in: STATUSES }
  validate :parent_cannot_be_self_or_other_bucket

  scope :active, -> { where(status: "active") }

  private
    def parent_cannot_be_self_or_other_bucket
      return unless parent

      errors.add(:parent, "cannot reference itself") if persisted? && parent_id == id
      errors.add(:parent, "must belong to the same bucket") if parent.bucket_id != bucket_id
    end
end
