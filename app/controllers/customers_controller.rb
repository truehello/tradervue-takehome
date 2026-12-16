class CustomersController < ApplicationController
  before_action :set_customer, only: %i[ show edit update ]

  def index
    @query = params[:query].to_s.strip
    @customers = Customer.order(:name, :id).includes(:jobs)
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
      redirect_to @customer, notice: "Customer added."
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
    def set_customer
      @customer = Customer.find(params[:id])
    end

    def customer_params
      params.fetch(:customer, {}).permit(:name, :phone)
    end
end
