require "rails_helper"

RSpec.describe "Admin dashboard", type: :request do
  it "sends logged-out visitors to sign in" do
    get dashboard_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it "tells signed-in non-admins they don't have permission" do
    sign_in User.create!(email: "guest@example.com", password: "password123")

    get dashboard_path

    expect(response.body).to include("You do not have permission to view this page")
  end
end
