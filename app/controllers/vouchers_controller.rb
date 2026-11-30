class VouchersController < ApplicationController
  # Buying and viewing a voucher via its emailed link don't need an account
  before_action :authenticate_user!, except: [:new, :create, :thank_you, :view]
  before_action :set_categories
  before_action :set_voucher, only: [:show, :edit, :update]

  def new
    @voucher = Voucher.new
    authorize @voucher
  end

  def create
    @voucher = Voucher.create!(treatment: treatment,
                               treatment_name: treatment.title,
                               amount: price,
                               state: "pending",
                               user: current_user,
                               email: current_user&.email,
                               message: message,
                               voucher_code: voucher_code,
                               expiry_date: Date.today + 6.months)
    authorize @voucher
    checkout = Stripe::Checkout::Session.create({
      payment_method_types: ["card"],
      line_items: [{
        price_data: {
          currency: "gbp",
          unit_amount: price,
          product_data: {
            name: treatment.title
          }
        },
        quantity: 1,
      }],
      mode: 'payment',
      # Guests enter their email on Stripe's page; signed-in users have it prefilled
      customer_email: current_user&.email,
      metadata: {voucher_id: @voucher.id},
      # Stripe fills in {CHECKOUT_SESSION_ID}; it must stay unescaped
      success_url: "#{thank_you_vouchers_url}?session_id={CHECKOUT_SESSION_ID}",
      cancel_url: new_voucher_url
    }.compact)
    @voucher.update(checkout_session_id: checkout.id)
    redirect_to checkout.url, allow_other_host: true, status: :see_other
  end

  # Stripe redirects here after payment. The webhook may not have arrived yet,
  # so confirm with Stripe directly; VoucherFulfilment makes this idempotent.
  def thank_you
    session_id = params[:session_id].to_s
    @voucher = Voucher.find_by(checkout_session_id: session_id) if session_id.start_with?("cs_")
    return redirect_to(new_voucher_path, alert: "We couldn't find that purchase.") if @voucher.nil?

    authorize @voucher
    unless @voucher.paid?
      checkout = Stripe::Checkout::Session.retrieve(session_id)
      VoucherFulfilment.call(@voucher, email: checkout.customer_details&.email) if checkout.payment_status == "paid"
      @voucher.reload
    end
    @analytics_events = [purchase_event] if @voucher.paid?
  end

  # The emailed link downloads the voucher as a PDF
  def view
    @voucher = Voucher.find_by!(access_token: params[:token].to_s, state: "paid")
    authorize @voucher
    pdf = VoucherPdf.new(@voucher)
    send_data pdf.render, filename: pdf.filename, type: "application/pdf", disposition: "inline"
  end

  def index
    @vouchers = policy_scope(Voucher).order(created_at: :desc)
  end

  def show
    @subcategory_name = @voucher.treatment.subcategory.name
    authorize @voucher
    generate_qr_code
    respond_to do |format|
      format.html
    end
  end

  def edit
    authorize @voucher
  end

  def update
    authorize @voucher
    @voucher.update(voucher_params)
    if @voucher.save!
      redirect_to vouchers_path
    else
      render :edit
    end
  end

  private

  def voucher_params
    params.require(:voucher).permit(:price, :voucher_code, :expiry_date, :redeemed, :treatment_id)
  end

  def set_categories
    @categories ||= Category.all
  end

  def set_voucher
    @voucher ||= Voucher.find(params[:id])
  end

  def treatment
    @treatment ||= Treatment.find(params[:voucher][:treatment_id])
  end

  def price
    treatment.special_offer? ? treatment.offer_price_cents : treatment.standard_price_cents
  end

  def message
    @message ||= params[:voucher][:message]
  end

  def voucher_code
    letters = (0..9).to_a + ("a".."z").to_a + ("A".."Z").to_a
    Date.today.strftime("%Y%m") + letters.sample(8).join
  end

  # GA4 "purchase" event. The fixed id and transaction_id stop it counting
  # twice if the thank-you page is reloaded.
  def purchase_event
    {
      "id" => "purchase-#{@voucher.id}",
      "name" => "purchase",
      "transaction_id" => @voucher.id.to_s,
      # Voucher amounts have always been stored x100 (see the voucher emails)
      "value" => (@voucher.amount_cents / 10000.0).round(2),
      "currency" => "GBP",
      "items" => [{"item_name" => @voucher.treatment_name, "item_category" => "Gift voucher"}]
    }
  end

  def generate_qr_code
    qrcode = RQRCode::QRCode.new("https://www.water-lily.co.uk/vouchers/#{@voucher.id}")
    @svg = qrcode.as_svg(
      offset: 0,
      color: "000",
      shape_rendering: "crispEdges",
      module_size: 3
    )
  end
end
