// Google Analytics 4 / Google Ads, loaded only after the visitor accepts cookies.
// Configured by window.wlAnalytics (set in the layout when the tag IDs exist).
const CONSENT_KEY = 'wl-analytics-consent';
const SENT_KEY = 'wl-analytics-sent';
let loaded = false;

const config = () => window.wlAnalytics;

const readStorage = (storage, key) => {
  try { return storage.getItem(key); } catch (e) { return null; }
};
const writeStorage = (storage, key, value) => {
  try { storage.setItem(key, value); } catch (e) { /* private mode etc. */ }
};

const consent = () => readStorage(window.localStorage, CONSENT_KEY);

function gtag() { window.dataLayer.push(arguments); }

const consentState = (granted) => {
  const value = granted ? 'granted' : 'denied';
  return { ad_storage: value, analytics_storage: value, ad_user_data: value, ad_personalization: value };
};

const loadTags = () => {
  if (loaded) return;
  loaded = true;
  window.dataLayer = window.dataLayer || [];
  window.gtag = gtag;
  gtag('consent', 'default', consentState(true));
  gtag('js', new Date());
  // Page views are sent manually, because Turbolinks swaps pages without a full load
  config().tagIds.forEach((id) => gtag('config', id, { send_page_view: false }));
  const script = document.createElement('script');
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtag/js?id=${encodeURIComponent(config().tagIds[0])}`;
  document.head.appendChild(script);
};

const track = (name, params = {}) => {
  if (!loaded || consent() !== 'granted') return;
  gtag('event', name, params);
  const label = config().labels[name];
  if (config().adsId && label) {
    gtag('event', 'conversion', {
      send_to: `${config().adsId}/${label}`,
      value: params.value,
      currency: params.currency,
      transaction_id: params.transaction_id
    });
  }
};

// Server-recorded events (purchase, contact form) for this page, each sent once
const sendPageEvents = () => {
  const holder = document.getElementById('wl-analytics-events');
  if (!holder) return;
  let sent = [];
  try { sent = JSON.parse(readStorage(window.sessionStorage, SENT_KEY) || '[]'); } catch (e) { sent = []; }
  JSON.parse(holder.dataset.events).forEach(({ id, name, ...params }) => {
    if (sent.includes(id)) return;
    track(name, params);
    sent.push(id);
  });
  writeStorage(window.sessionStorage, SENT_KEY, JSON.stringify(sent.slice(-50)));
};

const startTracking = () => {
  loadTags();
  track('page_view', { page_location: window.location.href, page_title: document.title });
  sendPageEvents();
};

const setBannerVisible = (visible) => {
  const banner = document.querySelector('[data-cookie-banner]');
  if (banner) banner.hidden = !visible;
};

const bindDocumentListenersOnce = () => {
  if (document.wlAnalyticsBound) return;
  document.wlAnalyticsBound = true;

  document.addEventListener('click', (event) => {
    const target = event.target.closest('[data-cookie-accept], [data-cookie-reject], [data-cookie-settings], a[href]');
    if (!target) return;

    if (target.matches('[data-cookie-accept]')) {
      writeStorage(window.localStorage, CONSENT_KEY, 'granted');
      setBannerVisible(false);
      if (loaded) gtag('consent', 'update', consentState(true));
      startTracking();
    } else if (target.matches('[data-cookie-reject]')) {
      writeStorage(window.localStorage, CONSENT_KEY, 'denied');
      setBannerVisible(false);
      if (loaded) gtag('consent', 'update', consentState(false));
    } else if (target.matches('[data-cookie-settings]')) {
      event.preventDefault();
      setBannerVisible(true);
    } else if (target.href.startsWith('tel:')) {
      track('phone_click');
    } else if (target.hostname.endsWith('fresha.com')) {
      track('book_online_click', { link_url: target.href });
    }
  });
};

const initAnalytics = () => {
  if (!config()) return;
  bindDocumentListenersOnce();
  if (consent() === 'granted') {
    startTracking();
  } else if (consent() === null) {
    setBannerVisible(true);
  }
};

export { initAnalytics };
