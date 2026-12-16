class CustomersController < ApplicationController
  before_action :set_customer, only: %i[ show edit update ]

  def index
    @query = params[:query].to_s.strip
    @customers = Customer.by_name
    @customers = @customers.matching(@query) if @query.present?
  end

  def show
    @jobs = @customer.jobs.includes(:visits).order(created_at: :desc)
  end

  def new
    @customer = Customer.new
  end

  def create
    @customer = Customer.new(customer_params)

    if @customer.save
      # "for" only switches between two fixed pages, so it can't send anyone to another site.
      redirect_to booking_a_job? ? new_booking_path(customer_id: @customer.id) : @customer, notice: "Customer added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @customer.update(customer_params)
      redirect_to @customer, notice: "Customer details saved."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    # The Book job page links here to add a new customer, then carries on with them chosen.
    def booking_a_job?
      params[:for] == "booking"
    end
    helper_method :booking_a_job?

    def set_customer
      @customer = Customer.find(params[:id])
    end

    def customer_params
      params.fetch(:customer, {}).permit(:first_name, :last_name, :phone, :street, :city, :province)
    end
end
