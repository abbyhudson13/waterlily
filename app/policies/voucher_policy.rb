class VoucherPolicy < ApplicationPolicy
  attr_reader :user, :voucher

  def initialize(user, voucher)
    @user = user
    @voucher = voucher
  end

  def create?
    true
  end

  def new?
    true
  end

  def edit?
    user.admin
  end

  def update?
    user.admin
  end

  def show?
    user.present? && (@voucher.user == user || user.admin)
  end

  # The thank-you page is reached with the Stripe session id, and the view
  # page with the voucher's secret token; both are checked in the controller
  def thank_you?
    true
  end

  def view?
    true
  end

  class Scope < Scope
    def resolve
      if user.admin?
        scope.all
      else
        scope.where(user: user)
      end
    end
  end
end
