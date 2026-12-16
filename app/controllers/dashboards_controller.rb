class DashboardsController < ApplicationController
  include DaySchedule

  def show
    load_day_schedule
    @today_totals = day_totals(Date.current)
    @yesterday_totals = day_totals(Date.yesterday)
    @overdue = Visit.overdue.order(:ends_at, :id).includes(:technician, job: :customer)
    @awaiting_return = Job.awaiting_return.order(:created_at, :id).includes(:customer, :visits)
    @completed_jobs = Job.completed_on(@date).order(completed_at: :desc, id: :desc).includes(:customer)
    @closed_jobs = Job.closed_on(@date).order(closed_at: :desc, id: :desc).includes(:customer)
  end

  private
    # Scheduled counts every visit booked for the day, including those since started or completed,
    # so today can be compared with yesterday at any hour.
    def day_totals(date)
      counts = Visit.not_canceled.on_day(date).group(:status).count
      counts.merge("scheduled" => counts.values.sum)
    end
end
