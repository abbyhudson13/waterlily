# Marks a voucher paid and sends the confirmation emails exactly once,
# whichever of the Stripe webhook or the thank-you page sees the payment first.
class VoucherFulfilment
  def self.call(voucher, email:)
    voucher.update_columns(email: email) if voucher.email.blank? && email.present?

    marked = Voucher.where(id: voucher.id, state: "pending").update_all(state: "paid", updated_at: Time.current)
    return false if marked.zero?

    voucher.reload
    UserNotifierMailer.voucher_purchase_email(voucher).deliver_now
    UserNotifierMailer.notify_waterlily_email(voucher).deliver_now
    true
  end
end
