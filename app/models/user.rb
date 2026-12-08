class User < ApplicationRecord
  ROLES = %w[ customer admin ].freeze
  MIN_PASSWORD_LENGTH = 12

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :ahoy_visits, class_name: "Ahoy::Visit", dependent: :nullify
  has_many :ahoy_events, class_name: "Ahoy::Event", dependent: :nullify

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, inclusion: { in: ROLES }
  validates :password, length: { minimum: MIN_PASSWORD_LENGTH }, if: -> { new_record? || password.present? }

  before_validation :set_default_role, on: :create

  def admin?
    role == "admin"
  end

  def display_name
    name.presence || email_address
  end

  private
    def set_default_role
      self.role = "customer" if role.blank?
    end
end
