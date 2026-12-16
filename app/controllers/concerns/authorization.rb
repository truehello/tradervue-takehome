module Authorization
  extend ActiveSupport::Concern

  included do
    before_action :require_permission
    helper_method :allowed_to?
  end

  private
    def require_permission
      render "shared/forbidden", formats: :html, status: :forbidden unless allowed_to?(controller_path, action_name)
    end

    def allowed_to?(controller, action)
      AccessPolicy.allows?(Current.user, controller, action)
    end
end
