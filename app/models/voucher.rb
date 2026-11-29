class Voucher < ApplicationRecord
  belongs_to :treatment
  monetize :amount_cents
  # Guests can buy without an account; they get a secret link by email instead
  belongs_to :user, optional: true
  has_secure_token :access_token
  validates :treatment_id, presence: true

  def paid?
    state == "paid"
  end

  def created_at_formatted
    created_at.strftime("%d %b %Y")
  end

  def expiry_date_formatted
    expiry_date.strftime("%d %b %Y")
  end
end
