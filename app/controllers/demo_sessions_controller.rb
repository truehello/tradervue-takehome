class DemoSessionsController < ApplicationController
  allow_unauthenticated_access

  def create
    return head :not_found unless DemoLogin.enabled?

    user = DemoLogin.find_user(params[:account])
    return if user && sign_in_and_redirect(user)

    redirect_to new_session_path, alert: "That test login isn't available."
  end
end
