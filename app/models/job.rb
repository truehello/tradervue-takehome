class Job < ApplicationRecord
  belongs_to :customer
  has_many :visits, dependent: :restrict_with_error

  normalizes :title, :address, with: ->(value) { value.squish }
  normalizes :closed_reason, with: ->(value) { value.strip }

  validates :title, presence: true, length: { maximum: 100 }
  validates :address, presence: true, length: { maximum: 200 }
  validates :description, length: { maximum: 2000 }
  validates :closed_reason, presence: true, length: { maximum: 500 }, if: :closed?

  scope :open, -> { where(completed_at: nil, closed_at: nil) }
  scope :completed_on, ->(date) { where(completed_at: date.in_time_zone.all_day) }
  scope :closed_on, ->(date) { where(closed_at: date.in_time_zone.all_day) }
  # The office queue: work remains and no visit is scheduled or in progress.
  scope :awaiting_booking, -> { open.where.not(id: Visit.active.select(:job_id)) }
  scope :awaiting_return, -> { awaiting_booking.where(id: Visit.completed.select(:job_id)) }

  def complete?
    completed_at.present?
  end

  # Closed means the office ended the job without finishing it. A job is never both complete and closed.
  def closed?
    closed_at.present?
  end

  def open?
    !complete? && !closed?
  end

  def last_completed_visit
    visits.select(&:completed?).max_by(&:finished_at)
  end

  def needs_return_visit?
    open? && visits.none?(&:active?) && last_completed_visit.present?
  end

  # A job is complete when its latest completed visit finished the repair and no other visit is arranged.
  def update_completion
    visits.reset
    finished = visits.none?(&:active?) && last_completed_visit&.outcome_finished?
    update!(completed_at: finished ? completed_at || Time.current : nil)
  end

  # Returns true when saved. Otherwise it leaves the job alone and explains why in errors.
  # Booking locks the job too, so a visit can't be booked while the job is being closed.
  def close(reason)
    saved = with_lock do
      next refuse("This job is already #{closed? ? "closed" : "complete"}.") unless open?
      next refuse("This job can't be closed yet. Cancel or finish its booked visits first.") if visits.active.exists?

      update(closed_at: Time.current, closed_reason: reason.to_s)
    end

    restore_attributes unless saved
    saved
  end

  private
    def refuse(message)
      errors.add(:base, message)
      false
    end
end
