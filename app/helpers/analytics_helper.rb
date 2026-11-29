# Google Analytics 4 / Google Ads tracking. Off unless the tag IDs are set
# (Heroku config vars), and the tags only load after cookie consent.
module AnalyticsHelper
  def analytics_enabled?
    analytics_config[:tagIds].any?
  end

  def analytics_config
    @analytics_config ||= {
      tagIds: [ENV["GOOGLE_TAG_ID"], ENV["GOOGLE_ADS_ID"]].select(&:present?),
      adsId: ENV["GOOGLE_ADS_ID"].presence,
      labels: {
        purchase: ENV["GOOGLE_ADS_VOUCHER_LABEL"].presence,
        contact_form: ENV["GOOGLE_ADS_CONTACT_LABEL"].presence,
        phone_click: ENV["GOOGLE_ADS_PHONE_LABEL"].presence,
        book_online_click: ENV["GOOGLE_ADS_BOOKING_LABEL"].presence
      }.compact
    }
  end

  # Events recorded on the server for this page view: from a redirect (flash)
  # or set by the controller (@analytics_events). Each has an id so the browser
  # sends it only once, even if Turbolinks shows the page again from cache.
  def analytics_events
    (Array.wrap(flash[:analytics_event]) + Array.wrap(@analytics_events)).map do |event|
      event = event.to_h.stringify_keys
      event["id"] ||= SecureRandom.uuid
      event
    end
  end
end
