class DashboardsController < ApplicationController
  include DaySchedule

  def show
    load_day_schedule
    @counts = @date == Date.current ? @day_counts : Visit.on_day(Date.current).group(:status).count
    @overdue = Visit.overdue.order(:ends_at, :id).includes(:technician, job: :customer)
    @awaiting_return = Job.awaiting_return.order(:created_at, :id).includes(:customer, :visits)
    @job_history = Job.completed_or_closed.order(Arel.sql("COALESCE(completed_at, closed_at) DESC"), id: :desc).includes(:customer)
  end
end
