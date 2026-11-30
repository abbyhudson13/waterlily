require "rails_helper"

RSpec.describe "Categories with no active treatments", type: :request do
  let!(:massage) { FactoryBot.create(:category) }
  let!(:waxing) { FactoryBot.create(:category, name: "waxing", description: "Waxing") }

  before do
    Treatment.create!(title: "Thai Massage", time: 60, standard_price: 50, subcategory: FactoryBot.create(:subcategory, category: massage))
    Treatment.create!(title: "Full Leg Wax", time: 30, standard_price: 25, deactivated_at: Date.today,
      subcategory: FactoryBot.create(:subcategory, name: "Body Waxing", category: waxing))
  end

  it "leaves them out of the menu, home page and search suggestions" do
    get root_path

    expect(response.body).to include(%(href="#{category_path(massage)}"))
    expect(response.body).not_to include(%(href="#{category_path(waxing)}"))
    expect(response.body).not_to include("Body Waxing")
  end

end
