require "net/http"

# Printable A4 gift voucher, styled to match the website
class VoucherPdf
  include Prawn::View

  FONT_DIR = Rails.root.join("vendor/fonts/jost")
  LOGO = Rails.root.join("app/assets/images/waterlily-logo.png")

  CREAM = "FAF8F3"
  STONE = "F1EDE4"
  LINE = "E4DFD3"
  INK = "2E302A"
  MUTED = "6E7066"
  SAGE_DEEP = "5F6B3A"
  WHITE = "FFFFFF"
  FOOTER_HEIGHT = 64

  def initialize(voucher)
    @voucher = voucher
  end

  def document
    @document ||= Prawn::Document.new(page_size: "A4", margin: 0, info: {Title: "Waterlily gift voucher", Author: "Waterlily Tanning & Beauty"})
  end

  def filename
    "waterlily-gift-voucher-#{@voucher.voucher_code}.pdf"
  end

  def render
    setup_fonts
    draw_background
    # Everything above the footer; render must stay on one page (see the spec)
    bounding_box([56, bounds.top - 40], width: bounds.width - 112, height: bounds.height - 40 - FOOTER_HEIGHT - 8) do
      draw_header
      draw_photo
      draw_message
      draw_details_card
      draw_terms
    end
    draw_footer
    document.render
  end

  private

  def setup_fonts
    font_families.update("Jost" => {
      light: FONT_DIR.join("Jost-300.ttf").to_s,
      normal: FONT_DIR.join("Jost-400.ttf").to_s,
      bold: FONT_DIR.join("Jost-500.ttf").to_s
    })
    font "Jost"
    fill_color INK
  end

  def draw_background
    fill_color CREAM
    fill_rectangle [0, bounds.top], bounds.width, bounds.height
    fill_color INK
  end

  def draw_header
    image LOGO.to_s, width: 190, position: :center
    move_down 20
    eyebrow "GIFT VOUCHER"
    move_down 6
    font("Jost", style: :light) do
      text @voucher.treatment_name.to_s, size: 28, align: :center, leading: 2
    end
    move_down 18
  end

  def draw_photo
    photo = category_photo
    return unless photo

    image photo, fit: [bounds.width, 190], position: :center
    move_down 18
  rescue Prawn::Errors::UnsupportedImageType
    nil
  end

  def draw_message
    return if @voucher.message.blank?

    fill_color MUTED
    font("Jost", style: :light) do
      text_box "“#{@voucher.message.strip}”", at: [24, cursor], width: bounds.width - 48, height: 52,
        size: 17, align: :center, valign: :center, overflow: :shrink_to_fit, min_font_size: 11
    end
    fill_color INK
    move_down 70
  end

  def draw_details_card
    card_height = 112
    top = cursor
    fill_color WHITE
    stroke_color LINE
    fill_and_stroke_rounded_rectangle [0, top], bounds.width, card_height, 14
    fill_color INK

    qr_size = 84
    image qr_code, at: [bounds.width - qr_size - 14, top - 14], width: qr_size

    bounding_box([24, top - 16], width: bounds.width - qr_size - 62) do
      detail "VOUCHER CODE", @voucher.voucher_code, value_size: 20
      move_down 8
      detail "VALID UNTIL", @voucher.expiry_date&.strftime("%-d %B %Y"), value_size: 14
    end
    move_cursor_to top - card_height - 22
  end

  def draw_terms
    font("Jost", style: :bold) { text "How to use your voucher", size: 12 }
    move_down 6
    fill_color MUTED
    [
      voucher_description,
      "Valid for 6 months from purchase.",
      "To book, call us on 01603 613506 or email indulge@water-lily.co.uk.",
      "Please bring this voucher (printed or on your phone) to your appointment."
    ].each do |line|
      fill_color SAGE_DEEP
      fill_circle [3, cursor - 6.5], 1.8
      fill_color MUTED
      indent(14) { text line, size: 10, leading: 3 }
      move_down 3
    end
    fill_color INK
  end

  def draw_footer
    fill_color STONE
    fill_rectangle [0, FOOTER_HEIGHT], bounds.width, FOOTER_HEIGHT
    fill_color SAGE_DEEP
    text_box "Waterlily Tanning & Beauty", at: [0, 46], width: bounds.width, align: :center, size: 10, style: :bold
    fill_color MUTED
    text_box "16 Timberhill, Norwich NR1 3LB  ·  01603 613506  ·  www.water-lily.co.uk",
      at: [0, 30], width: bounds.width, align: :center, size: 9
    fill_color INK
  end

  def eyebrow(label)
    fill_color SAGE_DEEP
    font("Jost", style: :bold) { text label, size: 9, align: :center, character_spacing: 2.5 }
    fill_color INK
  end

  def detail(label, value, value_size:)
    fill_color MUTED
    font("Jost", style: :bold) { text label, size: 8, character_spacing: 1.8 }
    fill_color INK
    move_down 2
    text value.to_s, size: value_size
  end

  def voucher_description
    if @voucher.treatment.subcategory&.name == "Vouchers"
      "This voucher gives you a credit of #{@voucher.treatment_name.split.first} to spend on any treatment at Waterlily."
    else
      "This voucher is for the treatment above (#{@voucher.treatment.time} minutes), or any treatment at Waterlily of the same value."
    end
  end

  # Same target as the voucher page's QR code: the admin view, for staff to scan
  def qr_code
    url = Rails.application.routes.url_helpers.voucher_url(@voucher, host: ENV.fetch("DOMAIN", "www.water-lily.co.uk"), protocol: "https")
    png = RQRCode::QRCode.new(url).as_png(size: 360, border_modules: 1, color: INK, fill: WHITE)
    StringIO.new(png.to_s)
  end

  # The category photo lives on Cloudinary; the voucher still renders without it.
  # Fetched uncropped (c_limit) so nothing is cut off; Prawn scales it to fit.
  def category_photo
    key = @voucher.treatment.subcategory&.category&.photo&.key
    return if key.blank?

    url = Cloudinary::Utils.cloudinary_url(key, width: 1200, crop: :limit, format: "jpg", secure: true)
    response = Net::HTTP.get_response(URI(url))
    StringIO.new(response.body) if response.is_a?(Net::HTTPSuccess)
  rescue StandardError => e
    Rails.logger.warn("VoucherPdf: couldn't fetch category photo: #{e.class}")
    nil
  end
end
