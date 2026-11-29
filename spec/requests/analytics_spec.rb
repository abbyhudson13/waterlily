require "rails_helper"

RSpec.describe "Google Analytics", type: :request do
  def enable_analytics
    allow(ENV).to receive(:[]).and_call_original
    {
      "GOOGLE_TAG_ID" => "G-TEST123",
      "GOOGLE_ADS_ID" => "AW-999",
      "GOOGLE_ADS_VOUCHER_LABEL" => "voucherLabel",
      "GOOGLE_ADS_CONTACT_LABEL" => "contactLabel"
    }.each { |key, value| allow(ENV).to receive(:[]).with(key).and_return(value) }
  end

  def page_events
    json = response.body[/id="wl-analytics-events" hidden data-events="([^"]*)"/, 1]
    json ? JSON.parse(CGI.unescapeHTML(json)) : []
  end

  it "adds nothing from Google until the tag IDs are configured" do
    get root_path

    expect(response.body).not_to include("googletagmanager", "wlAnalytics", "data-cookie-banner", "UA-176434059")
  end

  context "with tag IDs configured" do
    before { enable_analytics }

    it "renders the tag config and the consent banner, but never loads Google's script itself" do
      get root_path

      expect(response.body).to include("window.wlAnalytics")
      expect(response.body).to include('"tagIds":["G-TEST123","AW-999"]')
      expect(response.body).to include("data-cookie-banner", "Cookie settings")
      expect(response.body).not_to include("googletagmanager.com/gtag/js")
    end

    it "records a contact form conversion on the page after sending a message" do
      allow(InvisibleCaptcha).to receive(:timestamp_enabled).and_return(false)
      allow(InvisibleCaptcha).to receive(:spinner_enabled).and_return(false)

      post contacts_path, params: {contact: {name: "Sam", email: "sam@example.com", message: "Do you do lash lifts?"}}
      follow_redirect!

      expect(page_events.map { |e| e["name"] }).to eq(["contact_form"])
    end
  end
end
