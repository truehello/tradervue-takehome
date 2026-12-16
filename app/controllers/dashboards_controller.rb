class DashboardsController < ApplicationController
  include DaySchedule

  def show
    load_day_schedule
    @counts = @date == Date.current ? @day_counts : Visit.on_day(Date.current).group(:status).count
    @overdue = Visit.overdue.order(:ends_at, :id).includes(:technician, job: :customer)
    @awaiting_return = Job.awaiting_return.order(:created_at, :id).includes(:customer, :visits)
    @completed_jobs = Job.completed_on(@date).order(completed_at: :desc, id: :desc).includes(:customer)
    @closed_jobs = Job.closed_on(@date).order(closed_at: :desc, id: :desc).includes(:customer)
  end
end
