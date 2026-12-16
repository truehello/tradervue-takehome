class BookingsController < ApplicationController
  def new
    customer = Customer.find_by(id: params[:customer_id])
    @job_booking = JobBooking.new(job: Job.new(customer: customer, address: customer&.address),
      booking: Booking.new(date: params[:date].presence || Booking.next_bookable_date))
  end

  def create
    @job_booking = JobBooking.new(job: Job.new(job_params), booking: Booking.new(booking_params),
      schedule_later: params[:schedule_later] == "1")

    if @job_booking.save
      redirect_to @job_booking.job, notice: notice_for(@job_booking)
    else
      render :new, status: @job_booking.conflict? ? :conflict : :unprocessable_entity
    end
  end

  private
    def notice_for(job_booking)
      return "Job saved. It's in the unscheduled list until you book a visit." if job_booking.schedule_later

      customer = job_booking.job.customer
      "Job booked. Call #{customer.name} at #{customer.phone} to confirm the time."
    end

    def job_params
      params.fetch(:job, {}).permit(:customer_id, :title, :address, :description)
    end

    def booking_params
      params.fetch(:booking, {}).permit(:technician_id, :date, :start_time, :end_time)
    end
end
