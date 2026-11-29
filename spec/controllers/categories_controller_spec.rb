require "rails_helper"

RSpec.describe CategoriesController, type: :controller do
  let!(:category) { FactoryBot.create(:category) }

  describe "GET #show" do
    it "is successful" do
      get(:show, params: {name: category.name})
      expect(response).to be_successful
    end

    it "raises not found (a 404 in production) for an unknown category" do
      expect { get(:show, params: {name: "cosmetic_treatments"}) }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end
end
