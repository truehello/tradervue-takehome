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
  validate :resolve_visits_before_moving_to_office, on: :employee_management

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  scope :employees, -> { where(role: EMPLOYEE_ROLES.keys) }

  def work_schedule
    WeeklySchedule.new(weekly_hours)
  end

  private
    def valid_working_hours
      work_schedule.errors.each { errors.add(:base, it) }
    end

    def resolve_visits_before_moving_to_office
      if office? && role_in_database == "technician" && visits.active.exists?
        errors.add(:base, "Reassign, cancel, or finish this technician's active visits before changing their role to Office.")
      end
    end
end
