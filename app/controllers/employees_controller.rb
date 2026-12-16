class EmployeesController < ApplicationController
  before_action :set_employee, only: %i[ edit update ]
  rescue_from ActiveRecord::RecordNotUnique, with: :duplicate_email

  def index
    @show_inactive = params[:show_inactive] == "1"
    @employees = User.employees.order(:name, :id)
    @employees = @employees.active unless @show_inactive
  end

  def new
    @employee = User.new(weekly_hours: WeeklySchedule::NEW_EMPLOYEE_WEEK)
  end

  def create
    @employee = User.new(employee_params.reverse_merge(weekly_hours: WeeklySchedule::NEW_EMPLOYEE_WEEK))
    respond_to_save(@employee.save(context: :employee_management), :new, "Employee added.")
  end

  def edit
  end

  def update
    # Booking holds a shared lock on the same employee while checking their eligibility and hours.
    saved = @employee.with_lock do
      @employee.assign_attributes(employee_params)
      @employee.save(context: :employee_management)
    end
    notice = if @employee.saved_change_to_active?
      @employee.active? ? "Employee reactivated." : "Employee deactivated."
    else
      "Employee updated."
    end
    respond_to_save(saved, :edit, notice)
  end

  private
    def set_employee
      @employee = User.employees.find(params[:id])
    end

    def employee_params
      day_fields = WeeklySchedule::DAYS.map { |day| { day => %i[ start end ] } }
      fields = [ :name, :email_address, :role, { weekly_hours: day_fields } ]
      fields << :password if action_name == "create"
      fields << :active if action_name == "update"
      params.expect(employee: fields).to_h
    end

    def respond_to_save(saved, form, notice)
      if saved
        redirect_to settings_path, notice: notice, status: :see_other
      else
        render form, status: :unprocessable_entity
      end
    end

    def duplicate_email
      @employee.errors.add(:email_address, :taken)
      render(@employee.persisted? ? :edit : :new, status: :unprocessable_entity)
    end
end
