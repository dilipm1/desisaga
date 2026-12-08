module Authentication
  extend ActiveSupport::Concern

  SESSION_TTL = 14.days

  included do
    before_action :require_authentication
    helper_method :authenticated?, :current_user
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session.present?
    end

    def current_user
      resume_session&.user
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      return unless (session_id = cookies.signed[:session_id])

      Session.active.includes(:user).find_by(id: session_id)
    end

    def request_authentication
      if (request.get? || request.head?) && !request.xhr?
        session[:return_to_after_authenticating] = request.fullpath
      end
      redirect_to main_app.login_url
    end

    def after_authentication_url
      target = session.delete(:return_to_after_authenticating)
      return target if target.is_a?(String) && target.match?(/\A\/(?![\/\\])/)

      main_app.root_url
    end

    def start_new_session_for(user)
      preserved_cart = session[:cart]
      return_to = session[:return_to_after_authenticating]
      reset_session
      session[:cart] = preserved_cart if preserved_cart.present?
      session[:return_to_after_authenticating] = return_to if return_to.present?

      user.sessions.create!(
        user_agent: request.user_agent.to_s.truncate(255),
        ip_address: request.remote_ip
      ).tap do |user_session|
        Current.session = user_session
        cookies.signed[:session_id] = {
          value: user_session.id,
          expires: SESSION_TTL.from_now,
          httponly: true,
          same_site: :lax,
          secure: Rails.env.production?
        }
      end
    end

    def terminate_session
      Current.session&.destroy
      Current.session = nil
      cookies.delete(:session_id, same_site: :lax, httponly: true, secure: Rails.env.production?)
      reset_session
    end
end
