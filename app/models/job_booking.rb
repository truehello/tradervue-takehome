# The Book job page: adds a job and books its first visit in one step, or leaves the visit for later.
# If the visit can't be booked, the job isn't saved either.
class JobBooking
  include ActiveModel::Model

  attr_accessor :job, :booking, :schedule_later

  delegate :conflict?, to: :booking

  def save
    return false unless everything_valid?

    Job.transaction do
      job.save!
      schedule_later || book_visit || raise(ActiveRecord::Rollback)
    end || false
  end

  private
    # Checks both halves before saving, so every problem is listed at once.
    def everything_valid?
      parts = schedule_later ? [ job ] : [ job, booking ]
      parts.reject(&:valid?).each { copy_errors it }
      errors.none?
    end

    def book_visit
      booking.visit = job.visits.new
      booking.version = job.lock_version
      booking.save || copy_errors(booking)
    end

    def copy_errors(part)
      part.errors.full_messages.each { errors.add(:base, it) }
      false
    end
end
