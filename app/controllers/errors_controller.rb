class ErrorsController < ApplicationController
  allow_unauthenticated_access
  skip_forgery_protection

  def not_found
    render_not_found
  end
end
