class DashboardsController < ApplicationController
  def show
    @counts = Visit.on_day(Date.current).group(:status).count
    @overdue = Visit.overdue.order(:ends_at, :id).includes(:technician, job: :customer)
    @awaiting_return = Job.awaiting_return.order(:created_at, :id).includes(:customer, :visits)
  end
end
