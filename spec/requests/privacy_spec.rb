require "rails_helper"

RSpec.describe "Privacy page", type: :request do
  it "is linked from every page's footer" do
    get root_path

    expect(response.body).to include(%(href="#{privacy_path}"))
  end

  it "explains cookies and how to change consent" do
    get privacy_path

    expect(response).to be_successful
    expect(response.body).to include("Privacy &amp; cookie policy", "Google Analytics", "data-cookie-settings", "ico.org.uk")
  end

  it "doesn't load fonts from Google" do
    get root_path

    expect(response.body).not_to include("fonts.googleapis.com")
  end
end
