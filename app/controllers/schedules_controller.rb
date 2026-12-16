class SchedulesController < ApplicationController
  include DaySchedule

  def show
    load_day_schedule
    @queue = Job.awaiting_booking.order(:created_at, :id).includes(:customer, :visits)
  end
end
