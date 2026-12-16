# When a technician is free on one day, for the booking form's time lists. It gives times only, with no job or customer details.
class AvailabilitiesController < ApplicationController
  include DaySchedule

  def show
    technician = User.technician.find(params[:technician_id])
    render json: technician.free_windows(requested_date, moving: params[:moving])
  end
end
