require "rails_helper"

RSpec.describe VoucherPdf do
  let(:category) { FactoryBot.create(:category) }
  let(:subcategory) { FactoryBot.create(:subcategory, category: category) }
  let(:treatment) do
    Treatment.create!(title: "Aromatherapy Back, Neck and Shoulder Massage", time: 45,
                      standard_price_cents: 3700, subcategory: subcategory)
  end
  let(:voucher) do
    Voucher.create!(treatment: treatment, treatment_name: treatment.title, amount: 3700, state: "paid",
                    email: "buyer@example.com", voucher_code: "202611abcDEF", expiry_date: Date.new(2027, 5, 29),
                    message: "Happy birthday! " * 30)
  end

  before { allow_any_instance_of(described_class).to receive(:category_photo).and_return(nil) }

  it "fits on one page, even with a long message" do
    pdf = described_class.new(voucher)
    pdf.render

    expect(pdf.document.page_count).to eq(1)
  end

  it "names the file after the voucher code" do
    expect(described_class.new(voucher).filename).to eq("waterlily-gift-voucher-202611abcDEF.pdf")
  end
end
