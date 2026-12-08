class Admin::BaseController < ApplicationController
  before_action :require_admin
  before_action :disable_caching

  layout "admin"

  private
    def require_admin
      return if current_user&.admin?

      respond_to do |format|
        format.html { redirect_to root_path, alert: "Admin access only." }
        format.any { head :forbidden }
      end
    end

    def disable_caching
      response.headers["Cache-Control"] = "no-store"
    end
end
