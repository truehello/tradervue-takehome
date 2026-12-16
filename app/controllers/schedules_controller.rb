class SchedulesController < ApplicationController
  def show
    @date = requested_date
    # "list", or nil for the timeline. Links leave nil out of the address.
    @view = "list" if params[:view] == "list"
    @technicians = User.technician.order(:name)
    @visits = Visit.where.not(status: "canceled").on_day(@date).in_time_order.includes(:technician, job: :customer).to_a
    @counts = @visits.map(&:status).tally
    @queue = Job.awaiting_booking.order(:created_at, :id).includes(:customer, :visits)
  end

  private
    def requested_date
      Date.iso8601(params[:date].to_s)
    rescue Date::Error
      Date.current
    end
end
