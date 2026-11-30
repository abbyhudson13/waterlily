class CategoriesController < ApplicationController
  before_action :authenticate_user!, only: [:new, :create]
  before_action :set_categories
  def new
    @category = Category.new
    authorize @category
  end

  def create
    @category = Category.new(category_params)
    authorize @category
    if @category.save!
      redirect_to root_path
    else
      render :new
    end
  end

  def index
  end

  def show
    @category = Category.with_active_treatments.find_by(name: params[:name]) || Category.with_active_treatments.find_by(id: params[:name])
    raise ActiveRecord::RecordNotFound unless @category
  end

  private

  def category_params
    params.require(:name).permit(:description, :photo)
  end

  def set_categories
    @categories = Category.all
  end
end
