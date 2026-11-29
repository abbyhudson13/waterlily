require "rails_helper"

RSpec.describe "Online booking links", type: :request do
  it "links to Fresha from the menu, opening in a new tab" do
    get root_path

    expect(response.body).to include(%(href="#{ApplicationHelper::FRESHA_BOOKING_URL}"))
    expect(response.body).to match(/<a[^>]+target="_blank"[^>]+rel="noopener"[^>]+href="#{Regexp.escape(ApplicationHelper::FRESHA_BOOKING_URL)}"|<a[^>]+href="#{Regexp.escape(ApplicationHelper::FRESHA_BOOKING_URL)}"[^>]+target="_blank"/)
  end
end
