class StripeCheckoutSessionService
  def call(event)
    checkout = event.data.object
    voucher = Voucher.find_by(checkout_session_id: checkout.id)
    return if voucher.nil? || checkout.payment_status != "paid"

    VoucherFulfilment.call(voucher, email: checkout.customer_details&.email)
  end
end
