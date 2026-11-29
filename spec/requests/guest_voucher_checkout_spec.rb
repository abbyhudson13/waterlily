require "rails_helper"

RSpec.describe "Gift voucher checkout", type: :request do
  let(:category) do
    FactoryBot.create(:category).tap do |c|
      c.photo.attach(io: StringIO.new("image"), filename: "massage.jpg", content_type: "image/jpeg")
    end
  end
  let(:subcategory) { FactoryBot.create(:subcategory, category: category) }
  let(:treatment) do
    Treatment.create!(title: "Aromatherapy Full Body Massage", time: 60,
                      standard_price_cents: 4200, subcategory: subcategory)
  end
  let(:checkout_url) { "https://checkout.stripe.com/c/pay/cs_test_123" }
  let(:stripe_session) { double(id: "cs_test_123", url: checkout_url) }

  before do
    Cloudinary.config(cloud_name: "test")
    allow_any_instance_of(VoucherPdf).to receive(:category_photo).and_return(nil)
    ActionMailer::Base.deliveries.clear
    allow(Stripe::Checkout::Session).to receive(:create).and_return(stripe_session)
  end

  def buy_voucher
    post vouchers_path, params: {voucher: {treatment_id: treatment.id, message: "Happy birthday!"}}
  end

  def stripe_says_paid(email: "buyer@example.com")
    allow(Stripe::Checkout::Session).to receive(:retrieve).with("cs_test_123")
      .and_return(double(payment_status: "paid", customer_details: double(email: email)))
  end

  describe "starting checkout" do
    it "lets a guest buy without logging in and sends them to Stripe" do
      buy_voucher

      expect(response).to redirect_to(checkout_url)
      voucher = Voucher.last
      expect(voucher).to have_attributes(user: nil, email: nil, state: "pending", checkout_session_id: "cs_test_123")
      expect(voucher.access_token).to be_present
      expect(Stripe::Checkout::Session).to have_received(:create).with(
        hash_including(
          success_url: a_string_ending_with("/vouchers/thank_you?session_id={CHECKOUT_SESSION_ID}"),
          cancel_url: a_string_ending_with("/vouchers/new")
        )
      ) { |args| expect(args).not_to have_key(:customer_email) }
    end

    it "prefills the email for a signed-in customer and links the voucher to them" do
      user = User.create!(email: "member@example.com", password: "password123")
      sign_in user

      buy_voucher

      expect(Voucher.last).to have_attributes(user: user, email: "member@example.com")
      expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(customer_email: "member@example.com"))
    end
  end

  describe "the thank-you page" do
    before { buy_voucher }

    it "confirms the payment, emails the voucher link once and shows it" do
      stripe_says_paid
      voucher = Voucher.last

      get thank_you_vouchers_path(session_id: "cs_test_123")
      get thank_you_vouchers_path(session_id: "cs_test_123")

      voucher.reload
      expect(voucher).to have_attributes(state: "paid", email: "buyer@example.com")
      expect(response.body).to include(view_voucher_path(voucher.access_token))
      expect(ActionMailer::Base.deliveries.map(&:to)).to contain_exactly(["buyer@example.com"], ["indulge@water-lily.co.uk"])
      customer_email = ActionMailer::Base.deliveries.first
      expect(customer_email.html_part.body.decoded).to include("http://localhost:3000/vouchers/view/#{voucher.access_token}")
      expect(customer_email.attachments.map(&:filename)).to eq(["waterlily-gift-voucher-#{voucher.voucher_code}.pdf"])
      expect(customer_email.attachments.first.body.decoded).to start_with("%PDF")
    end

    it "records a GA4 purchase with the voucher value when analytics is on" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("GOOGLE_TAG_ID").and_return("G-TEST123")
      stripe_says_paid
      voucher = Voucher.last

      get thank_you_vouchers_path(session_id: "cs_test_123")

      json = CGI.unescapeHTML(response.body[/id="wl-analytics-events" hidden data-events="([^"]*)"/, 1])
      expect(JSON.parse(json)).to contain_exactly(hash_including(
        "id" => "purchase-#{voucher.id}", "name" => "purchase", "transaction_id" => voucher.id.to_s,
        "value" => 42.0, "currency" => "GBP"
      ))
    end

    it "waits for confirmation if Stripe hasn't marked it paid yet" do
      allow(Stripe::Checkout::Session).to receive(:retrieve)
        .and_return(double(payment_status: "unpaid", customer_details: nil))

      get thank_you_vouchers_path(session_id: "cs_test_123")

      expect(Voucher.last.state).to eq("pending")
      expect(response.body).to include("confirming your payment")
      expect(ActionMailer::Base.deliveries).to be_empty
    end

    it "sends unknown sessions back to the voucher page" do
      get thank_you_vouchers_path(session_id: "cs_test_unknown")

      expect(response).to redirect_to(new_voucher_path)
    end
  end

  describe "the Stripe webhook" do
    it "marks the voucher paid with the buyer's email and only emails once" do
      buy_voucher
      event = Stripe::Event.construct_from(
        type: "checkout.session.completed",
        data: {object: {id: "cs_test_123", payment_status: "paid", customer_details: {email: "buyer@example.com"}}}
      )

      2.times { StripeCheckoutSessionService.new.call(event) }

      expect(Voucher.last).to have_attributes(state: "paid", email: "buyer@example.com")
      expect(ActionMailer::Base.deliveries.size).to eq(2)
    end
  end

  describe "viewing a voucher by its link" do
    before do
      buy_voucher
      stripe_says_paid
      get thank_you_vouchers_path(session_id: "cs_test_123")
    end

    it "downloads a paid voucher as a PDF without logging in" do
      voucher = Voucher.last

      get view_voucher_path(voucher.access_token)

      expect(response).to be_successful
      expect(response.media_type).to eq("application/pdf")
      expect(response.headers["Content-Disposition"]).to include("waterlily-gift-voucher-#{voucher.voucher_code}.pdf")
      expect(response.body).to start_with("%PDF")
    end

    it "rejects a wrong token" do
      get view_voucher_path("not-a-real-token")

      expect(response).to have_http_status(:not_found)
    end

    it "hides vouchers that aren't paid yet" do
      Voucher.last.update!(state: "pending")

      get view_voucher_path(Voucher.last.access_token)

      expect(response).to have_http_status(:not_found)
    end

    it "still requires a login for the admin page by id" do
      get voucher_path(Voucher.last)

      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
