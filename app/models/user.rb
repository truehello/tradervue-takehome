class User < ApplicationRecord
  EMPLOYEE_ROLES = { "office" => "Office", "technician" => "Service technician" }.freeze

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :visits, foreign_key: :technician_id, inverse_of: :technician, dependent: :restrict_with_error

  # What each role may do is in app/policies/access_policy.rb.
  enum :role, AccessPolicy::ROLES.keys.index_by(&:itself), validate: true

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }, on: :employee_management
  validates :role, inclusion: { in: EMPLOYEE_ROLES.keys, message: "is invalid. Choose Office or Service technician." }, on: :employee_management
  validates :password, length: { minimum: 12 }, on: :employee_management, if: :new_record?
  validate :valid_working_hours, on: :employee_management
  validate :resolve_visits_before_leaving_schedule, on: :employee_management

  after_update :revoke_sessions, if: -> { saved_change_to_active?(to: false) }

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  scope :employees, -> { where(role: EMPLOYEE_ROLES.keys) }
  scope :active, -> { where(active: true) }

  def work_schedule
    WeeklySchedule.new(weekly_hours)
  end

  # The parts of the shift with no visit booked, such as [["09:00", "10:00"], ["12:00", "17:00"]].
  # Leaves out the visit being moved, so its own time counts as free.
  def free_windows(date, moving: nil)
    opening, closing = work_schedule.on(WeeklySchedule.day_for(date))
    return [] unless opening

    windows = visits.where.not(status: "canceled").where.not(id: moving).on_day(date).in_time_order.map do |visit|
      starts, ends = [ visit.starts_at, visit.ends_at ].map { it.strftime("%H:%M") }
      window = [ opening, [ starts, closing ].min ]
      opening = [ opening, ends ].max
      window
    end

    [ *windows, [ opening, closing ] ].select { |from, to| from < to }
  end

  private
    def valid_working_hours
      work_schedule.errors.each { errors.add(:base, it) }
    end

    def resolve_visits_before_leaving_schedule
      return unless role_in_database == "technician" && (office? || will_save_change_to_active?(to: false))
      return unless visits.active.exists?

      action = active? ? "changing their role to Office" : "deactivating them"
      errors.add(:base, "Reassign, cancel, or finish this technician's active visits before #{action}.")
    end

    def revoke_sessions
      sessions.delete_all
    end
end
