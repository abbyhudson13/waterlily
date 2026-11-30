class Category < ApplicationRecord
  has_many :subcategories, dependent: :destroy
  has_many :treatments, through: :subcategories
  has_one_attached :photo

  # Categories whose treatments have all been deactivated are hidden from the site
  scope :with_active_treatments, -> { where(id: Subcategory.with_active_treatments.select(:category_id)) }

  def to_param
    name
  end

  def public_name
    name.split("_").map(&:capitalize).join(" ")
  end
end
