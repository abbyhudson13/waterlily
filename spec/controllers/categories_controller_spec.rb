require "rails_helper"

RSpec.describe CategoriesController, type: :controller do
  let!(:category) { FactoryBot.create(:category) }

  before { Treatment.create!(title: "Thai Massage", time: 60, standard_price: 50, subcategory: FactoryBot.create(:subcategory, category: category)) }

  describe "GET #show" do
    it "is successful" do
      get(:show, params: {name: category.name})
      expect(response).to be_successful
    end

    it "raises not found (a 404 in production) for an unknown category" do
      expect { get(:show, params: {name: "cosmetic_treatments"}) }.to raise_error(ActiveRecord::RecordNotFound)
    end

    it "raises not found for a category whose treatments are all deactivated" do
      waxing = FactoryBot.create(:category, name: "waxing")
      Treatment.create!(title: "Full Leg Wax", time: 30, standard_price: 25, deactivated_at: Date.today,
        subcategory: FactoryBot.create(:subcategory, name: "Body Waxing", category: waxing))

      expect { get(:show, params: {name: waxing.name}) }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
