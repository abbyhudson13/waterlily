class UserNotifierMailer < ApplicationMailer
  default from: "indulge@water-lily.co.uk"

  def voucher_purchase_email(voucher)
    @voucher = voucher
    attach_voucher_pdf
    mail(to: @voucher.email,
         subject: "Your Waterlily gift voucher")
  end

  def notify_waterlily_email(voucher)
    @voucher = voucher
    attach_voucher_pdf
    mail(to: "indulge@water-lily.co.uk",
         subject: "A gift voucher has been purchased!")
  end

  def auto_reply_email(name, email)
    @name = name
    mail(to: email, subject: "Thank you for your message.")
  end

  private

  def attach_voucher_pdf
    pdf = VoucherPdf.new(@voucher)
    attachments[pdf.filename] = {mime_type: "application/pdf", content: pdf.render}
  end
end
