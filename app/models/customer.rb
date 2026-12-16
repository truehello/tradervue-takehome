class Customer < ApplicationRecord
  has_many :jobs, dependent: :restrict_with_error

  normalizes :name, :phone, with: ->(value) { value.squish }

  validates :name, presence: true, length: { maximum: 100 }
  validates :phone, presence: true, length: { maximum: 30 }

  scope :matching, ->(query) {
    pattern = "%#{sanitize_sql_like(query)}%"
    where("name ILIKE :pattern OR phone ILIKE :pattern", pattern: pattern)
  }
end
