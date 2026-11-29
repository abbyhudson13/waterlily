class UserNotifierMailer < ApplicationMailer
  default from: "indulge@water-lily.co.uk"

  def voucher_purchase_email(voucher)
    @voucher = voucher
    mail(to: @voucher.email,
         subject: "Your Waterlily gift voucher")
  end

  def notify_waterlily_email(voucher)
    @voucher = voucher
    mail(to: "indulge@water-lily.co.uk",
         subject: "A gift voucher has been purchased!")
  end

  def auto_reply_email(name, email)
    @name = name
    mail(to: email, subject: "Thank you for your message.")
  end
end
