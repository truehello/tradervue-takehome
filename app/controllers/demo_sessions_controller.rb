class DemoSessionsController < ApplicationController
  allow_unauthenticated_access

  def create
    return head :not_found unless DemoLogin.enabled?

    if user = DemoLogin.find_user(params[:account])
      sign_in_and_redirect user
    else
      redirect_to new_session_path, alert: "That test login isn't available. Run bin/rails db:seed to create the demo accounts."
    end
  end
end
