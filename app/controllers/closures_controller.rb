# Closes a job that won't be finished, such as when the customer abandons the repair.
class ClosuresController < ApplicationController
  before_action :set_job

  def new
  end

  def create
    @reason = params.fetch(:closure, {}).permit(:reason)[:reason]

    if @job.close(@reason)
      redirect_to @job, notice: "Job closed."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def set_job
      @job = Job.find(params[:job_id])
    end
end
