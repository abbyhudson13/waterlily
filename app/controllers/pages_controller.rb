class PagesController < ApplicationController
  before_action :set_categories, :set_offers
  before_action :authenticate_user!, only: :dashboard
  def set_categories
    @categories = Category.with_active_treatments.where.not(name: "vouchers")
  end

  def set_offers
    @special_offers = Treatment.where(special_offer: true)
  end

  def home
    @subcategories = Subcategory.with_active_treatments.pluck(:name).sort
  end

  # Photos live in app/assets/images/gallery (full size) and gallery/thumbs,
  # shown in filename order
  def gallery
    @photos = Dir[Rails.root.join("app/assets/images/gallery/*.jpg")].map { |path| File.basename(path) }.sort
  end

  def privacy
  end

  def dashboard
    @treatments = policy_scope(Treatment)
  end
end
