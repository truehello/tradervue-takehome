module DaySchedule
  private
    def load_day_schedule
      @date = requested_date
      @view = "list" if params[:view] == "list"
      @visits = Visit.where.not(status: "canceled").on_day(@date).in_time_order.includes(:technician, job: :customer).to_a
      @technicians = User.active.technician.or(User.where(id: @visits.map(&:technician_id))).order(:name)
      @day_counts = @visits.map(&:status).tally
    end

    def requested_date
      Date.iso8601(params[:date].to_s)
    rescue Date::Error
      Date.current
    end
end
