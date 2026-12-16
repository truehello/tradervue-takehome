class Customer < ApplicationRecord
  PROVINCES = {
    "AB" => "Alberta", "BC" => "British Columbia", "MB" => "Manitoba", "NB" => "New Brunswick",
    "NL" => "Newfoundland and Labrador", "NS" => "Nova Scotia", "NT" => "Northwest Territories", "NU" => "Nunavut",
    "ON" => "Ontario", "PE" => "Prince Edward Island", "QC" => "Quebec", "SK" => "Saskatchewan", "YT" => "Yukon"
  }.freeze

  has_many :jobs, dependent: :restrict_with_error

  attribute :province, default: "BC"
  normalizes :first_name, :last_name, :phone, :street, :city, with: ->(value) { value.squish }

  validates :first_name, :last_name, presence: true, length: { maximum: 50 }
  validates :phone, presence: true, length: { maximum: 30 }
  # Street and city together fit in a job's service address, which is filled in from here.
  validates :street, presence: true, length: { maximum: 120 }
  validates :city, presence: true, length: { maximum: 60 }
  validates :province, inclusion: { in: PROVINCES.keys, message: "must be chosen from the list" }

  scope :by_name, -> { order(:first_name, :last_name, :id) }
  # Looks in the full name, the phone number, the customer's own address and the addresses of their jobs.
  scope :matching, ->(query) {
    pattern = "%#{sanitize_sql_like(query)}%"
    where("concat_ws(' ', first_name, last_name) ILIKE :pattern OR phone ILIKE :pattern
      OR concat_ws(', ', street, city, province) ILIKE :pattern", pattern: pattern)
      .or(where(id: Job.where("address ILIKE ?", pattern).select(:customer_id)))
  }

  def name
    "#{first_name} #{last_name}"
  end

  def address
    [ street, city, province ].join(", ")
  end
end
