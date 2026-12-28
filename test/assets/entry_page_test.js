// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { EntryPage } from "../../assets/javascripts/views/content/entry_page.js";

/**
 * An entry page showing `html`, without the DOM that building one needs.
 *
 * @param {string} html
 * @param {string[]} [classes]
 * @returns {EntryPage}
 */
const pageShowing = (html, classes = []) =>
  Object.assign(Object.create(EntryPage.prototype), {
    cacheMap: {},
    cacheStack: [],
    entry: { filePath: () => "/javascript/map.html" },
    el: {
      innerHTML: html,
      classList: {
        /** @param {string} name */
        contains: (name) => classes.includes(name),
      },
    },
  });

test("keeps a page that was left in memory", () => {
  const page = pageShowing("<h1>map</h1>");
  page.cache();
  assert.deepEqual(page.cacheMap, { "/javascript/map.html": "<h1>map</h1>" });
});

// It used to be kept like any other page, and then shown on every later visit,
// even once the entry had loaded with Retry.
test("doesn't keep the load error in memory", () => {
  const page = pageShowing("<h1>The page failed to load.</h1>", [
    EntryPage.errorClass,
  ]);
  page.cache();
  assert.deepEqual(page.cacheMap, {});
  assert.deepEqual(page.cacheStack, []);
});
