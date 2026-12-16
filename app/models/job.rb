class Job < ApplicationRecord
  belongs_to :customer
  has_many :visits, dependent: :restrict_with_error

  normalizes :title, :address, with: ->(value) { value.squish }

  validates :title, presence: true, length: { maximum: 100 }
  validates :address, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 2000 }

  scope :open, -> { where(completed_at: nil) }
  # The office queue: work remains and no visit is scheduled or in progress.
  scope :awaiting_booking, -> { open.where.not(id: Visit.active.select(:job_id)) }
  scope :awaiting_return, -> { awaiting_booking.where(id: Visit.completed.select(:job_id)) }

  def complete?
    completed_at.present?
  end

  def last_completed_visit
    visits.select(&:completed?).max_by(&:finished_at)
  end

  def needs_return_visit?
    !complete? && visits.none?(&:active?) && last_completed_visit.present?
  end

  # A job is complete when its latest completed visit finished the repair and no other visit is arranged.
  def update_completion
    visits.reset
    finished = visits.none?(&:active?) && last_completed_visit&.outcome_finished?
    update!(completed_at: finished ? completed_at || Time.current : nil)
  end
end
