class JobHistoriesController < ApplicationController
  def show
    @job = Job.find(params[:id])
    @visits = @job.visits.includes(:technician).order(starts_at: :desc, id: :desc)
  end
end
