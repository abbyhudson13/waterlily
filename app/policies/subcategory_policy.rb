class SubcategoryPolicy < ApplicationPolicy
  def create?
    user.admin
  end
end
