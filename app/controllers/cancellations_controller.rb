class CancellationsController < ApplicationController
  def create
    visit = Visit.find(params[:visit_id])
    expected_version = Integer(params[:version].to_s, 10, exception: false)

    if visit.cancel(expected_version: expected_version)
      customer = visit.job.customer
      redirect_to visit.job, notice: "Visit canceled. Call #{customer.name} at #{customer.phone} to confirm the change if needed."
    else
      redirect_to visit.job, alert: visit.errors.full_messages.to_sentence
    end
  end
end
