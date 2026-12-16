class Session < ApplicationRecord
  # One booking day, 7 a.m. to 7 p.m.
  LIFETIME = 12.hours

  belongs_to :user

  scope :active, -> { where(created_at: LIFETIME.ago..) }
  scope :expired, -> { where(created_at: ...LIFETIME.ago) }
end
