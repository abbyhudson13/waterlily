class ApplicationController < ActionController::Base
  include Pundit::Authorization

  rescue_from Pundit::NotAuthorizedError do
    redirect_to root_path, alert: "You do not have permission to do that"
  end

  def default_url_options
    {host: ENV["DOMAIN"] || "localhost:3000"}
  end
end
