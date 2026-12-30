// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

// First, since the views and the app import each other.
import "../../assets/javascripts/app/app.js";
import { BasePage } from "../../assets/javascripts/views/pages/base.js";

/**
 * Renders a page with a hundred code blocks.
 *
 * @param {number} interval The milliseconds between two frames.
 * @returns {number[]} How many blocks each frame painted.
 */
const paint = (interval) => {
  let painted = 0;
  /** @type {((timing: number) => void)[]} */
  const frames = [];
  Object.assign(globalThis, {
    Prism: { highlightElement: () => painted++ },
    requestAnimationFrame: (/** @type {(timing: number) => void} */ fn) =>
      frames.push(fn),
  });

  const block = {
    classList: { add: () => {} },
    getAttribute: () => "js",
    lastElementChild: null,
  };
  const page = Object.assign(Object.create(BasePage.prototype), {
    entry: { doc: { type: "mdn" } },
    addClass: () => {},
    html: () => {},
    activate: () => {},
    findAll: () => Array(100).fill(block),
  });
  page.render("");

  const counts = [];
  for (let timing = 1000; frames.length; timing += interval) {
    const before = painted;
    frames.shift()?.(timing);
    counts.push(painted - before);
  }
  return counts;
};

// The frames used to be painted without their timing, so that every one of
// them got ten blocks.
test("paints more code blocks per frame while the frames are fast", () => {
  assert.deepEqual(paint(16), [10, 13, 16, 20, 25, 16]);
});

test("paints ten code blocks per frame while the frames are slow", () => {
  assert.deepEqual(paint(40), Array(10).fill(10));
});
