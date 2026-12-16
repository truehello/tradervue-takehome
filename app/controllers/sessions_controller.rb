class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    reject_sign_in "Too many sign-in attempts. Wait three minutes and try again.", status: :too_many_requests
  }

  def new
  end

  def create
    # to_s turns missing or nested values into a failed sign-in instead of a server error.
    user = User.authenticate_by(email_address: params[:email_address].to_s, password: params[:password].to_s)

    if user
      destination = session[:return_to_after_authenticating] || root_url
      start_new_session_for user
      redirect_to destination
    else
      reject_sign_in "Email or password is incorrect.", status: :unprocessable_entity
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private
    def reject_sign_in(message, status:)
      flash.now[:alert] = message
      render :new, status: status
    end
end
