class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  # What each role may do is in app/policies/access_policy.rb.
  enum :role, AccessPolicy::ROLES.keys.index_by(&:itself), validate: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }
end
