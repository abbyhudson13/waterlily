/* eslint no-console:0 */
// Bundled by esbuild (`yarn build`) into app/assets/builds/packs/application.js
// and included in the layout with javascript_include_tag 'packs/application'.
import 'bootstrap';
import { initMapbox } from '../plugins/init_mapbox';
import { initGalleryLightbox } from '../plugins/gallery_lightbox';
import { initAnalytics } from '../plugins/analytics';


document.addEventListener('turbolinks:load', () => {
  initMapbox();
  initGalleryLightbox();
  initAnalytics();
})
