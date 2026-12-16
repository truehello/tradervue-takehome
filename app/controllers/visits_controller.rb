class VisitsController < ApplicationController
  before_action :set_new_visit, only: %i[ new create ]
  before_action :set_visit, only: %i[ edit update ]

  def new
    @booking = Booking.for(@visit, date: params[:date])
  end

  def create
    save_booking "Visit booked.", form: :new
  end

  def edit
    @booking = Booking.for(@visit)
  end

  def update
    save_booking "Visit rescheduled.", form: :edit
  end

  private
    def set_new_visit
      @visit = Job.find(params[:job_id]).visits.new
    end

    def set_visit
      @visit = Visit.find(params[:id])
    end

    def save_booking(message, form:)
      @booking = Booking.new(booking_params.merge(visit: @visit))

      if @booking.save
        customer = @visit.job.customer
        redirect_to @visit.job, notice: "#{message} Call #{customer.name} at #{customer.phone} to confirm the time."
      else
        @booking.refresh_version
        render form, status: @booking.conflict? ? :conflict : :unprocessable_entity
      end
    end

    def booking_params
      params.fetch(:booking, {}).permit(:technician_id, :date, :start_time, :end_time, :version)
    end
end
