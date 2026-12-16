module DaySchedule
  private
    def load_day_schedule
      @date = requested_date
      @view = "list" if params[:view] == "list"
      @technicians = User.technician.order(:name)
      @visits = Visit.where.not(status: "canceled").on_day(@date).in_time_order.includes(:technician, job: :customer).to_a
      @day_counts = @visits.map(&:status).tally
    end

    def requested_date
      Date.iso8601(params[:date].to_s)
    rescue Date::Error
      Date.current
    end
end
