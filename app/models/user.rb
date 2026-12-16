class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :visits, foreign_key: :technician_id, inverse_of: :technician, dependent: :restrict_with_error

  # What each role may do is in app/policies/access_policy.rb.
  enum :role, AccessPolicy::ROLES.keys.index_by(&:itself), validate: true

  validates :name, presence: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
