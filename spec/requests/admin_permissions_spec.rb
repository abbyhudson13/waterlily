require "rails_helper"

RSpec.describe "Admin-only actions", type: :request do
  let(:customer) { User.create!(email: "customer@example.com", password: "password123") }
  let(:admin) { User.create!(email: "admin@example.com", password: "password123", admin: true) }
  let(:category) { FactoryBot.create(:category) }
  let(:subcategory) { FactoryBot.create(:subcategory, category: category) }
  let!(:treatment) { Treatment.create!(title: "Thai Massage", time: 60, standard_price: 50, subcategory: subcategory) }
  let(:treatment_params) { {treatment: {title: "Changed", time: 30, standard_price: 1, subcategory_id: subcategory.id}} }

  def attempt_every_treatment_change
    post deactivate_treatment_path(treatment)
    patch treatment_path(treatment), params: treatment_params
    post treatments_path, params: treatment_params
    delete treatment_path(treatment)
  end

  it "sends logged-out visitors to sign in without changing treatments" do
    expect { attempt_every_treatment_change }.not_to change { Treatment.order(:id).pluck(:title, :deactivated_at) }
    expect(response).to redirect_to(new_user_session_path)
  end

  it "stops signed-in customers changing treatments" do
    sign_in customer

    expect { attempt_every_treatment_change }.not_to change { Treatment.order(:id).pluck(:title, :deactivated_at) }
    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("You do not have permission to do that")
  end

  it "stops customers creating categories and subcategories" do
    sign_in customer

    expect {
      post subcategories_path, params: {subcategory: {name: "New", category_id: category.id}}
    }.not_to change(Subcategory, :count)
    get new_category_path
    expect(response).to redirect_to(root_path)
  end

  it "stops customers editing someone else's voucher" do
    voucher = Voucher.create!(treatment: treatment, treatment_name: treatment.title, amount: 50, state: "paid", redeemed: false)
    sign_in customer

    patch voucher_path(voucher), params: {voucher: {redeemed: true}}

    expect(voucher.reload.redeemed).to be(false)
  end

  it "lets admins deactivate and edit treatments" do
    sign_in admin

    post deactivate_treatment_path(treatment)
    patch treatment_path(treatment), params: treatment_params

    expect(treatment.reload).to have_attributes(title: "Changed", active?: false)
  end
end
