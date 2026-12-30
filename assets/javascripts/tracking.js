// @ts-check

// Loads the analytics vendors, but only in production and only once the user
// has consented. Without consent, whatever they left behind is cleared out.
// Gauges' snippet is the vendor's own bootstrap, kept as they ship it.

import { app } from "./app/app.js";
import { config } from "./app/config.js";
import { page, resetAnalytics, trackingRefused } from "./lib/page.js";
import { settingsStore } from "./lib/settings_store.js";

/**
 * Loads Google Analytics 4 and reports every navigation. The page views are
 * sent from here, not by gtag.js, as they carry the documentation.
 *
 * @param {string} id
 */
const loadGoogleAnalytics = (id) => {
  const queue = (window.dataLayer = window.dataLayer || []);
  // gtag.js only takes `arguments` objects for commands, not arrays.
  /** @type {(...args: unknown[]) => void} */
  const gtag = function () {
    queue.push(arguments);
  };

  gtag("js", new Date());
  gtag("config", id, {
    send_page_view: false,
    allow_google_signals: false,
    allow_ad_personalization_signals: false,
  });

  const script = document.createElement("script");
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtag/js?id=${id}`;
  document.head.appendChild(script);

  page.track(() => {
    gtag("event", "page_view", {
      page_location: location.href,
      documentation: app.router.context?.doc?.slug_without_version,
    });
  });
};

try {
  if (config.env === "production") {
    if (settingsStore.get("analyticsConsent") === 1 && !trackingRefused()) {
      if (config.ga_measurement_id) {
        loadGoogleAnalytics(config.ga_measurement_id);
      }

      page.track(function () {
        if (window._gauges) _gauges.push(["track"]);
        else
          (function () {
            var _gauges = _gauges || [];
            (function () {
              var a = document.createElement("script");
              (a.type = "text/javascript"),
                (a.async = !0),
                (a.id = "gauges-tracker"),
                a.setAttribute("data-site-id", "51c15f82613f5d7819000067"),
                (a.src = "https://secure.gaug.es/track.js");
              var b = document.getElementsByTagName("script")[0];
              b.parentNode.insertBefore(a, b);
            })();
          })();
      });
    } else {
      resetAnalytics();
    }
  }
} catch (e) {}
