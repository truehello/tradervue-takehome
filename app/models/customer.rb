class Customer < ApplicationRecord
  has_many :jobs, dependent: :restrict_with_error

  normalizes :name, :phone, with: ->(value) { value.squish }

  validates :name, presence: true, length: { maximum: 100 }
  validates :phone, presence: true, length: { maximum: 30 }

  scope :matching, ->(query) {
    pattern = "%#{sanitize_sql_like(query)}%"
    where("name ILIKE :pattern OR phone ILIKE :pattern", pattern: pattern)
      .or(where(id: Job.where("address ILIKE ?", pattern).select(:customer_id)))
  }

  # Addresses belong to jobs, so this is where the customer last asked for work.
  def latest_address
    jobs.max_by(&:created_at)&.address
  end
end
