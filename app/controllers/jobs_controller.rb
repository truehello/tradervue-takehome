class JobsController < ApplicationController
  before_action :set_job

  def show
    @visits = @job.visits.includes(:technician).order(starts_at: :desc, id: :desc)
  end

  def edit
  end

  def update
    if @job.update(job_params)
      redirect_to @job, notice: "Job details saved."
    else
      render :edit, status: :unprocessable_entity
    end
  rescue ActiveRecord::StaleObjectError
    @job.reload
    @job.errors.add(:base, "Someone else changed this job while you were editing. Their version is shown below. Make your change again.")
    render :edit, status: :conflict
  end

  private
    def set_job
      @job = Job.find(params[:id])
    end

    def job_params
      params.fetch(:job, {}).permit(:title, :address, :description, :lock_version)
    end
end
