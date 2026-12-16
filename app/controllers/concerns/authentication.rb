module Authentication
  extend ActiveSupport::Concern

  included do
    # Keep pages out of browser storage, so Back can't reveal one after sign-out.
    # This includes the sign-in page, because Turbo loads later pages inside it.
    before_action :no_store
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, :require_permission, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      Session.active.joins(:user).merge(User.active).find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    end

    def request_authentication
      # Only pages are worth returning to, not the data a page asks for in the background.
      session[:return_to_after_authenticating] = request.url if (request.get? || request.head?) && !request.format.json?
      redirect_to new_session_path
    end

    def sign_in_and_redirect(user)
      destination = session[:return_to_after_authenticating] || root_url
      # Deactivation takes the same lock and removes existing sessions.
      new_session = user.with_lock do
        if user.active?
          user.sessions.expired.delete_all
          user.sessions.create!
        end
      end
      return false unless new_session

      # Switching accounts ends the session this browser already had.
      resume_session&.destroy
      reset_session

      Current.session = new_session
      cookies.signed[:session_id] = {
        value: new_session.id,
        expires: Session::LIFETIME,
        httponly: true,
        same_site: :lax
      }
      redirect_to destination
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
      reset_session
    end
end
