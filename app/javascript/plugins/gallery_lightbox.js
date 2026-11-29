// Tap a gallery photo to view it large; arrows/swipe/keys move between photos
const initGalleryLightbox = () => {
  const gallery = document.querySelector('[data-gallery]');
  const lightbox = document.querySelector('[data-lightbox]');
  if (!gallery || !lightbox) return;

  const items = Array.from(gallery.querySelectorAll('[data-gallery-item]'));
  const image = lightbox.querySelector('[data-lightbox-image]');
  let current = 0;
  let touchStartX = null;

  const show = (index) => {
    current = (index + items.length) % items.length;
    const item = items[current];
    image.src = item.href;
    image.alt = item.querySelector('img').alt;
  };

  const open = (index) => {
    show(index);
    lightbox.hidden = false;
    document.body.classList.add('wl-lightbox-open');
    lightbox.querySelector('[data-lightbox-close]').focus();
  };

  const close = () => {
    lightbox.hidden = true;
    document.body.classList.remove('wl-lightbox-open');
    items[current].focus();
  };

  items.forEach((item, index) => {
    item.addEventListener('click', (event) => {
      event.preventDefault();
      open(index);
    });
  });

  lightbox.querySelector('[data-lightbox-close]').addEventListener('click', close);
  lightbox.querySelector('[data-lightbox-prev]').addEventListener('click', () => show(current - 1));
  lightbox.querySelector('[data-lightbox-next]').addEventListener('click', () => show(current + 1));
  // Clicking the dark backdrop (not the photo or buttons) closes it
  lightbox.addEventListener('click', (event) => {
    if (event.target === lightbox) close();
  });

  lightbox.addEventListener('touchstart', (event) => { touchStartX = event.touches[0].clientX; }, { passive: true });
  lightbox.addEventListener('touchend', (event) => {
    if (touchStartX === null) return;
    const distance = event.changedTouches[0].clientX - touchStartX;
    if (Math.abs(distance) > 50) show(current + (distance < 0 ? 1 : -1));
    touchStartX = null;
  });

  // Turbolinks keeps the document between visits, so bind keys once
  if (!document.wlGalleryKeysBound) {
    document.wlGalleryKeysBound = true;
    document.addEventListener('keydown', (event) => {
      const box = document.querySelector('[data-lightbox]');
      if (!box || box.hidden) return;
      if (event.key === 'Escape') box.querySelector('[data-lightbox-close]').click();
      if (event.key === 'ArrowLeft') box.querySelector('[data-lightbox-prev]').click();
      if (event.key === 'ArrowRight') box.querySelector('[data-lightbox-next]').click();
    });
  }
};

export { initGalleryLightbox };
