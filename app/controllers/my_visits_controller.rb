class MyVisitsController < ApplicationController
  before_action :set_visit, except: :index

  def index
    visits = my_visits.in_time_order.includes(job: :customer)
    @unfinished = visits.active.where(starts_at: ...Date.current.beginning_of_day)
    @today = visits.on_day(Date.current)
    @upcoming = visits.active.where(starts_at: Date.tomorrow.beginning_of_day..7.days.from_now.end_of_day)
  end

  def show
  end

  def update
    if @visit.save_notes(visit_params[:notes])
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
    if @visit.finish(outcome: visit_params[:outcome], notes: visit_params[:notes])
      redirect_to my_visits_path, notice: finished_message
    else
      show_errors
    end
  end

  private
    def my_visits
      AccessPolicy.visits_for_technician(Current.user)
    end

    def set_visit
      @visit = my_visits.find(params[:id])
      @earlier_visits = @visit.job.visits.completed.where.not(id: @visit.id).includes(:technician).order(starts_at: :desc)
    end

    def visit_params
      params.fetch(:visit, {}).permit(:outcome, :notes)
    end

    def show_errors
      @typed = visit_params
      render :show, status: :unprocessable_entity
    end

    def finished_message
      return "Visit finished. The office will book a return visit." if @visit.outcome_return_needed? && !@visit.job.visits.any?(&:active?)

      @visit.job.complete? ? "Visit finished and the job is complete." : "Visit finished. Another visit is still booked for this job."
    end
end
