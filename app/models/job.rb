class Job < ApplicationRecord
  belongs_to :customer

  normalizes :title, :address, with: ->(value) { value.squish }

  validates :title, presence: true, length: { maximum: 100 }
  validates :address, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 2000 }

  scope :open, -> { where(completed_at: nil) }

  def complete?
    completed_at.present?
  end
end
