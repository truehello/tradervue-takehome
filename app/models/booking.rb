# The office's booking form, for a new visit or a reschedule.
# It turns the form's date, start and end into a window, and explains conflicts with other bookings.
class Booking
  include ActiveModel::Model
  include ActiveModel::Attributes

  START_TIMES = (Visit::OPENS_AT...Visit::CLOSES_AT).flat_map { [ format("%02d:00", it), format("%02d:30", it) ] }[..-2].freeze
  # An hour after each start time, so from 8 a.m. to 7 p.m.
  END_TIMES = START_TIMES.map { format("%02d:%s", it.to_i + 1, it.last(2)) }.freeze

  attr_accessor :visit

  attribute :technician_id, :integer
  attribute :date, :date
  attribute :start_time, :string
  attribute :end_time, :string
  # The version of the job (new visit) or the visit (reschedule) that the form was loaded with.
  attribute :version, :integer

  validates :date, presence: true
  validates :date, comparison: { less_than_or_equal_to: -> { Booking.last_bookable_date },
    message: "must be no more than one year ahead" }, allow_nil: true
  validates :technician_id, inclusion: { in: -> { User.active.technician.ids }, message: "must be chosen" }
  validates :start_time, inclusion: { in: START_TIMES, message: "must be chosen from the list" }
  validates :end_time, inclusion: { in: END_TIMES, message: "must be chosen from the list" }

  def self.for(visit, date: nil)
    if visit.persisted?
      new(visit: visit, version: visit.lock_version, technician_id: visit.technician_id, date: visit.starts_at.to_date,
        start_time: visit.starts_at.strftime("%H:%M"), end_time: visit.ends_at.strftime("%H:%M"))
    else
      new(visit: visit, version: visit.job.lock_version, date: date || next_bookable_date)
    end
  end

  # Today, until the last start time has passed.
  def self.next_bookable_date
    Time.current <= Time.zone.parse("#{Date.current} #{START_TIMES.last}") ? Date.current : Date.tomorrow
  end

  def self.last_bookable_date
    Date.current.next_year
  end

  # True when someone else's booking or change got there first.
  def conflict?
    @conflict
  end

  def save
    return false unless valid?

    # Rails checks are only for clear messages. The database constraint is what stops two bookings at the same moment.
    Visit.transaction(requires_new: true) do
      visit.job.lock!
      visit.lock! if visit.persisted?
      still_bookable? && save_visit || raise(ActiveRecord::Rollback)
    end || false
  rescue ActiveRecord::ExclusionViolation, ActiveRecord::Deadlocked
    @conflict = true
    visit.restore_attributes if visit.persisted?
    name = @technician&.name || User.find_by(id: technician_id)&.name || "That technician"
    errors.add(:base, "#{name} is already booked during that time. Choose another time or technician.")
    false
  end

  # After a refusal, lets the same form be sent again against the latest version.
  def refresh_version
    self.version = (visit.persisted? ? visit.reload : visit.job.reload).lock_version
  end

  private
    def still_bookable?
      if visit.job.complete?
        errors.add(:base, "This job is already complete.")
      elsif visit.job.closed?
        errors.add(:base, "This job is closed.")
      elsif visit.persisted? && !visit.scheduled?
        errors.add(:base, "This visit can't be changed because it's #{visit.status.humanize.downcase}.")
      elsif version != (visit.persisted? ? visit : visit.job).lock_version
        errors.add(:base, "Someone else changed this #{visit.persisted? ? "visit" : "job"} since you opened the form. Check its visits before saving again.")
      end

      @conflict = errors.any?
      errors.none?
    end

    def save_visit
      # Other bookings can read the same employee while a settings edit must wait.
      @technician = User.active.technician.lock("FOR SHARE").find_by(id: technician_id)
      unless @technician
        errors.add(:technician_id, "must be chosen")
        return false
      end

      starts_at, ends_at = [ start_time, end_time ].map { Time.zone.parse("#{date.iso8601} #{it}") }
      visit.assign_attributes(technician: @technician, starts_at: starts_at, ends_at: ends_at)

      if visit.save(context: :booking)
        # Moves the job to a new version, so a coworker's older form for this job is refused.
        visit.job.touch
      else
        visit.errors.full_messages.each { errors.add(:base, it) }
        visit.restore_attributes if visit.persisted?
        false
      end
    end
end
