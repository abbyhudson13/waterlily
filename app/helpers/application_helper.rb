module ApplicationHelper
  # Online booking is handled by Fresha
  FRESHA_BOOKING_URL = "https://www.fresha.com/en-GB/a/waterlily-tanning-and-beauty-ltd-norwich-16-timber-hill-pngnjmdr".freeze

  def link_to_booking(text = "Book online", **options, &block)
    options = {target: "_blank", rel: "noopener"}.merge(options)
    block ? link_to(FRESHA_BOOKING_URL, **options, &block) : link_to(text, FRESHA_BOOKING_URL, **options)
  end
end
