class Visit < ApplicationRecord
  OPENS_AT = 7
  CLOSES_AT = 19
  STEP = 30.minutes
  MINIMUM_LENGTH = 1.hour
  DEFAULT_LENGTH = 2.hours

  belongs_to :job
  belongs_to :technician, class_name: "User"

  enum :status, %w[ scheduled in_progress completed canceled ].index_by(&:itself)
  enum :outcome, %w[ finished return_needed ].index_by(&:itself), prefix: true, validate: { allow_nil: true }

  validates :starts_at, :ends_at, presence: true
  validates :notes, length: { maximum: 2000 }
  validates :outcome, presence: { message: "must be chosen" }, if: :completed?
  validates :notes, presence: { message: "must say what the return visit needs" }, if: :outcome_return_needed?
  validate :technician_is_a_technician
  validate :window_fits_booking_hours, if: -> { starts_at && ends_at && (starts_at_changed? || ends_at_changed?) }
  # Runs for office bookings only. Finishing yesterday's visit today is allowed.
  validate :starts_in_the_future, on: :booking, if: :starts_at
  validate :within_technician_hours, on: :booking, if: -> { technician && starts_at && ends_at }

  scope :in_time_order, -> { order(:starts_at, :id) }
  scope :on_day, ->(date) { where(starts_at: date.in_time_zone.all_day) }
  scope :active, -> { where(status: %w[ scheduled in_progress ]) }
  scope :overdue, -> { active.where(ends_at: ..Time.current) }

  def active?
    scheduled? || in_progress?
  end

  def overdue?
    active? && ends_at <= Time.current
  end

  # The steps below return true when the change is saved. Otherwise they leave the visit alone and explain why in errors.

  def start(acting_technician_id: technician_id)
    change_status do
      raise ActiveRecord::RecordNotFound unless technician_id == acting_technician_id

      next refuse("This visit can't be started because it's #{status.humanize.downcase}.") unless scheduled?
      next refuse("This visit can't be started before its scheduled day.") if starts_at.to_date > Date.current

      update(status: "in_progress", started_at: Time.current)
    end
  end

  def finish(outcome:, notes:, expected_version: lock_version)
    change_status do
      next refuse_old_page unless expected_version == lock_version
      next refuse("Only a visit in progress can be finished.") unless in_progress?

      update(status: "completed", finished_at: Time.current, outcome: outcome.presence, notes: notes) && job.update_completion
    end
  end

  def save_notes(notes, expected_version: lock_version)
    change_status do
      next refuse_old_page unless expected_version == lock_version
      next refuse("Notes can be added once the visit has started.") unless in_progress? || completed?

      update(notes: notes)
    end
  end

  def cancel(expected_version: lock_version)
    change_status do
      next refuse("This visit can't be canceled because it's #{status.humanize.downcase}.") unless scheduled?
      next refuse("Review the current appointment before canceling. It may have changed since you opened this page.") unless expected_version == lock_version

      update(status: "canceled", canceled_at: Time.current) && job.update_completion
    end
  end

  # True when the visit changed after the page that sent these notes was opened.
  def conflict?
    errors.of_kind?(:base, :old_page)
  end

  private
    # Locks the job, then the visit, and reads both again, so two people can't act on the same old status.
    def change_status
      saved = transaction(requires_new: true) do
        job.lock!
        lock!
        yield || raise(ActiveRecord::Rollback)
      end

      restore_attributes unless saved
      saved || false
    end

    def refuse(message)
      errors.add(:base, message)
      false
    end

    # Checked before the status, so the technician always sees newer notes before they can replace them.
    def refuse_old_page
      errors.add(:base, :old_page, message: "This visit was updated after you opened this page. Check the saved notes below before saving yours.")
      false
    end

    def technician_is_a_technician
      errors.add(:technician, "must be a technician") if technician && !technician.technician?
    end

    def window_fits_booking_hours
      opening = starts_at.beginning_of_day.change(hour: OPENS_AT)
      closing = starts_at.beginning_of_day.change(hour: CLOSES_AT)

      errors.add(:base, "Visits must be between 7 a.m. and 7 p.m. on one day") if starts_at < opening || ends_at > closing
      errors.add(:base, "Visits must start and end on the half hour") unless [ starts_at, ends_at ].all? { (it.to_i % STEP).zero? }
      errors.add(:base, "Visits must last at least one hour") if ends_at - starts_at < MINIMUM_LENGTH
    end

    def starts_in_the_future
      errors.add(:base, "Choose a start time that hasn't passed") if starts_at < Time.current
    end

    def within_technician_hours
      day = WeeklySchedule.day_for(starts_at.to_date)
      starts, ends = technician.work_schedule.on(day)

      if starts.nil?
        errors.add(:base, "#{technician.name} is off on #{day.humanize}. Choose another day or technician.")
      elsif starts_at.strftime("%H:%M") < starts || ends_at.strftime("%H:%M") > ends
        hours = "#{WeeklySchedule.time_label(starts)} to #{WeeklySchedule.time_label(ends)}"
        errors.add(:base, "#{technician.name} works #{hours} on #{day.humanize}. Choose a time within those hours or another technician.")
      end
    end
end
