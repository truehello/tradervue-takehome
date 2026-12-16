class MyVisitsController < ApplicationController
  include DaySchedule

  before_action :set_visit, except: :index
  helper_method :visit_day_path

  def index
    @date = requested_date
    visits = my_visits.on_day(@date).in_time_order.includes(:job)
    now = Time.current
    @next_visit = visits.find { |visit| visit.scheduled? && visit.starts_at >= now }
    completed, unfinished = visits.partition(&:completed?)
    @visits = [ @next_visit, *unfinished, *completed ].compact.uniq
  end

  def show
  end

  def update
    if @visit.save_notes(visit_params.fetch(:notes), expected_version: page_version)
      redirect_to my_visit_path(@visit), notice: "Notes saved."
    else
      show_errors
    end
  end

  def start
    if @visit.start(acting_technician_id: Current.user.id)
      redirect_to my_visit_path(@visit), notice: "Visit started."
    else
      show_errors
    end
  end

  def finish
    if @visit.finish(outcome: visit_params[:outcome], notes: visit_params.fetch(:notes), expected_version: page_version)
      redirect_to visit_day_path, notice: finished_message
    else
      show_errors
    end
  end

  private
    def my_visits
      AccessPolicy.visits_for_technician(Current.user)
    end

    def visit_day_path
      date = @visit.starts_at.to_date
      date == Date.current ? my_visits_path : my_visits_path(date: date)
    end

    def set_visit
      @visit = my_visits.find(params[:id])
      @earlier_visits = @visit.job.visits.completed.where.not(id: @visit.id).includes(:technician).order(starts_at: :desc)
    end

    def visit_params
      params.fetch(:visit, {}).permit(:outcome, :notes, :version)
    end

    # The version of the visit that the page was opened with. A missing or invalid one never matches.
    def page_version
      Integer(visit_params[:version].to_s, 10, exception: false)
    end

    def show_errors
      @typed = visit_params
      render :show, status: @visit.conflict? ? :conflict : :unprocessable_entity
    end

    def finished_message
      return "Visit finished. The office will book a return visit." if @visit.outcome_return_needed? && !@visit.job.visits.any?(&:active?)

      @visit.job.complete? ? "Visit finished and the job is complete." : "Visit finished. Another visit is still booked for this job."
    end
end
