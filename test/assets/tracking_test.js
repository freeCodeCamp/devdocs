// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { config } from "../../assets/javascripts/app/config.js";
import { page } from "../../assets/javascripts/lib/page.js";
import { settingsStore } from "../../assets/javascripts/lib/settings_store.js";

const ID = "G-TEST";

/** @type {{ src?: string }[]} */
let scripts = [];
/** @type {any} */
const win = window;
/** @type {any} */
const nav = navigator;

let runs = 0;

/**
 * Evaluates tracking.js afresh, which decides as it loads.
 *
 * @param {{ consent?: number, id?: string, gpc?: boolean }} options
 */
const load = async ({ consent, id = ID, gpc = false }) => {
  scripts = [];
  delete win.dataLayer;
  delete win[`ga-disable-${ID}`];
  nav.globalPrivacyControl = gpc;
  config.env = "production";
  config.ga_measurement_id = id;
  settingsStore.get = (key) => (key === "analyticsConsent" ? consent : undefined);
  await import(`../../assets/javascripts/tracking.js?${runs++}`);
};

/** @returns {unknown[][]} The commands queued for gtag.js. */
const commands = () => (win.dataLayer || []).map((args) => Array.from(args));

/** @type {(() => void)[]} */
let trackers = [];

test.before(() => {
  page.track = (fn) => trackers.push(fn);
  Object.defineProperty(document, "head", {
    value: { appendChild: (script) => scripts.push(script) },
    configurable: true,
  });
});

test("nothing is loaded without consent, or when the browser refuses", async () => {
  for (const options of [{}, { consent: 0 }, { consent: 1, gpc: true }]) {
    trackers = [];
    await load(options);
    assert.deepEqual(scripts, []);
    assert.deepEqual(trackers, []);
    assert.equal(win[`ga-disable-${ID}`], true);
  }
});

test("Google Analytics isn't loaded without a measurement ID", async () => {
  await load({ consent: 1, id: "" });
  assert.deepEqual(scripts, []);
  assert.deepEqual(commands(), []);
});

test("with consent, every navigation is sent with its documentation", async () => {
  trackers = [];
  await load({ consent: 1 });

  assert.deepEqual(
    scripts.map((script) => script.src),
    [`https://www.googletagmanager.com/gtag/js?id=${ID}`],
  );
  const [, [command, id, options]] = commands();
  assert.deepEqual([command, id], ["config", ID]);
  assert.equal(/** @type {any} */ (options).send_page_view, false);

  location.href = "https://devdocs.io/css/color";
  app.router = /** @type {any} */ ({
    context: { doc: { slug_without_version: "css" } },
  });
  trackers[0]();
  assert.deepEqual(commands().at(-1), [
    "event",
    "page_view",
    { page_location: "https://devdocs.io/css/color", documentation: "css" },
  ]);
});
