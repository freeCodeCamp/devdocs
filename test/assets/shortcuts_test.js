// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { Shortcuts } from "../../assets/javascripts/app/shortcuts.js";

/**
 * Feeds a key event to the dispatcher the way the document listener would.
 *
 * @param {Shortcuts} shortcuts
 * @param {string} key
 * @param {KeyboardEventInit} modifiers
 * @param {{ type?: string, name?: string, value?: string, form?: object }} [target] The focused element.
 * @returns {boolean} Whether the event was swallowed.
 */
const press = (shortcuts, key, modifiers, target = {}) => {
  let defaultPrevented = false;
  shortcuts.onKeydown(
    /** @type {any} */ ({
      key,
      target,
      preventDefault: () => (defaultPrevented = true),
      ...modifiers,
    }),
  );
  return defaultPrevented;
};

// Ctrl/Cmd + Shift + arrow used to fall through the dispatcher entirely: the
// Ctrl branch only ran when Shift was up. It now scans the sidebar, which has
// to happen without disturbing the plain Ctrl chords next to it.
test("ctrl+shift+arrow scans the list, and the plain ctrl chords still jump", () => {
  const shortcuts = new Shortcuts();
  /** @type {string[]} */
  const triggered = [];
  for (const name of [
    "superShiftUp",
    "superShiftDown",
    "pageTop",
    "pageBottom",
  ]) {
    shortcuts.on(name, () => triggered.push(name));
  }

  const chord = { ctrlKey: true, shiftKey: true };
  assert.equal(press(shortcuts, "ArrowDown", chord), true);
  assert.equal(press(shortcuts, "ArrowUp", chord), true);
  assert.deepEqual(triggered, ["superShiftDown", "superShiftUp"]);

  press(shortcuts, "ArrowUp", { ctrlKey: true });
  press(shortcuts, "ArrowDown", { ctrlKey: true });
  assert.deepEqual(triggered.slice(2), ["pageTop", "pageBottom"]);
});

test("adding alt to the chord leaves the event alone", () => {
  const shortcuts = new Shortcuts();
  let triggered = false;
  shortcuts.on("superShiftDown", () => (triggered = true));

  assert.equal(
    press(shortcuts, "ArrowDown", {
      ctrlKey: true,
      shiftKey: true,
      altKey: true,
    }),
    false,
  );
  assert.equal(triggered, false);
});

// Alt rewrites the character a letter key produces, so `key` reads "ß" for
// alt + s on a Mac and none of the alt chords would fire.
test("the alt chords go by the key's position, not the character it types", () => {
  const shortcuts = new Shortcuts();
  let triggered = false;
  shortcuts.on("altS", () => (triggered = true));

  assert.equal(press(shortcuts, "ß", { code: "KeyS", altKey: true }), true);
  assert.equal(triggered, true);
});

test("alt + / shows the search results again", () => {
  const shortcuts = new Shortcuts();
  let triggered = false;
  shortcuts.on("altSlash", () => (triggered = true));

  assert.equal(press(shortcuts, "÷", { code: "Slash", altKey: true }), true);
  assert.equal(triggered, true);
});

test("typing a letter or a digit starts a search, whatever the script", () => {
  const shortcuts = new Shortcuts();
  let typed = 0;
  shortcuts.on("typing", () => typed++);

  for (const key of ["a", "Z", "7", "д"]) {
    assert.equal(press(shortcuts, key, {}), false, key);
  }
  assert.equal(typed, 4);

  press(shortcuts, "Shift", {});
  press(shortcuts, "F5", {});
  assert.equal(typed, 4);
});

test("IME keydowns neither fire shortcuts nor prevent the default action", () => {
  const shortcuts = new Shortcuts();
  /** @type {string[]} */
  const triggered = [];
  for (const name of ["enter", "escape", "down"]) {
    shortcuts.on(name, () => triggered.push(name));
  }

  const search = { type: "search", form: {} };
  for (const ime of [{ isComposing: true }, { keyCode: 229 }]) {
    assert.equal(press(shortcuts, "Enter", ime, search), false);
    assert.deepEqual(triggered, []);
    assert.equal(press(shortcuts, "Escape", ime, search), false);
    assert.equal(press(shortcuts, "ArrowDown", ime, search), false);
    assert.deepEqual(triggered, []);
  }

  assert.equal(press(shortcuts, "Enter", {}, search), false);
  assert.equal(press(shortcuts, "Escape", {}, search), true);
  assert.deepEqual(triggered, ["enter", "escape"]);
});

test("shift + space scrolls up only where space scrolls down", () => {
  const settings = { spaceScroll: 1, spaceTimeout: 0.5 };
  app.settings = /** @type {any} */ ({ get: (key) => settings[key] });

  const shortcuts = new Shortcuts();
  let scrolled = 0;
  shortcuts.on("pageUp", () => scrolled++);

  const shift = { shiftKey: true };
  const search = { type: "search", name: "q", form: {} };
  const filter = { type: "search", name: "", form: {} };
  assert.equal(press(shortcuts, " ", shift), true);
  assert.equal(press(shortcuts, " ", {}, search), true);
  assert.equal(press(shortcuts, " ", shift, search), true);
  assert.equal(scrolled, 2);

  // The documentation filter takes spaces even after a pause.
  shortcuts.lastKeypress = Date.now() - 1000;
  assert.equal(press(shortcuts, " ", {}, filter), false);
  assert.equal(press(shortcuts, " ", shift, filter), false);

  // In the middle of typing, it's part of the query.
  shortcuts.lastKeypress = Date.now();
  assert.equal(press(shortcuts, " ", shift, search), false);

  shortcuts.lastKeypress = null;
  settings.spaceScroll = 0;
  assert.equal(press(shortcuts, " ", shift, search), false);

  settings.spaceScroll = 1;
  assert.equal(press(shortcuts, " ", shift, { type: "text", form: {} }), false);
  assert.equal(scrolled, 2);
});

test("arrow keys adjust number and radio inputs instead of navigating", () => {
  const shortcuts = new Shortcuts();
  shortcuts.showTip = () => null;
  /** @type {unknown[]} */
  const triggered = [];
  shortcuts.on("all", (name) => triggered.push(name));

  const number = { type: "number", form: {} };
  const radio = { type: "radio" };
  const search = { type: "search", form: {} };
  for (const arrowScroll of [false, true]) {
    shortcuts.swapArrowKeysBehavior = () => arrowScroll;
    for (const key of ["ArrowUp", "ArrowDown"]) {
      assert.equal(press(shortcuts, key, {}, number), false);
      assert.equal(press(shortcuts, key, {}, radio), false);
    }
    assert.deepEqual(triggered, []);

    assert.equal(press(shortcuts, "ArrowDown", {}, search), true);
    assert.deepEqual(triggered, [arrowScroll ? "altDown" : "down"]);
    triggered.length = 0;
  }
});

test("arrowScroll leaves horizontal arrows to the browser and keeps alt+left/right for history", () => {
  const shortcuts = new Shortcuts();
  shortcuts.isMac = false;
  shortcuts.swapArrowKeysBehavior = () => true;
  shortcuts.showTip = () => null;
  /** @type {unknown[]} */
  const triggered = [];
  shortcuts.on("all", (name) => triggered.push(name));

  const search = { type: "search", value: "array", form: {} };
  for (const target of [search, {}]) {
    assert.equal(press(shortcuts, "ArrowLeft", {}, target), false);
    assert.equal(press(shortcuts, "ArrowRight", {}, target), false);
  }
  assert.deepEqual(triggered, []);

  for (const target of [search, {}]) {
    assert.equal(press(shortcuts, "ArrowLeft", { altKey: true }, target), true);
    assert.equal(press(shortcuts, "ArrowRight", { altKey: true }, target), true);
    assert.deepEqual(triggered, ["superLeft", "superRight"]);
    triggered.length = 0;
  }

  assert.equal(press(shortcuts, "ArrowUp", {}, search), true);
  assert.equal(press(shortcuts, "ArrowDown", {}, search), true);
  assert.deepEqual(triggered, ["altUp", "altDown"]);
  triggered.length = 0;

  assert.equal(press(shortcuts, "ArrowUp", { altKey: true }, search), true);
  assert.equal(press(shortcuts, "ArrowDown", { altKey: true }, search), true);
  assert.deepEqual(triggered, ["up", "down"]);
  triggered.length = 0;

  assert.equal(press(shortcuts, "ArrowUp", { shiftKey: true }, search), true);
  assert.equal(press(shortcuts, "ArrowDown", { shiftKey: true }, search), true);
  assert.equal(press(shortcuts, "ArrowLeft", { shiftKey: true }, {}), false);
  assert.equal(press(shortcuts, "ArrowRight", { shiftKey: true }, {}), false);
  assert.equal(press(shortcuts, "ArrowLeft", { shiftKey: true }, search), false);
  assert.equal(press(shortcuts, "ArrowRight", { shiftKey: true }, search), false);
  assert.deepEqual(triggered, ["up", "down", "left", "right"]);
  triggered.length = 0;

  shortcuts.isMac = true;
  assert.equal(press(shortcuts, "ArrowLeft", { altKey: true }, {}), false);
  assert.equal(press(shortcuts, "ArrowRight", { altKey: true }, {}), false);
  assert.deepEqual(triggered, []);
});
