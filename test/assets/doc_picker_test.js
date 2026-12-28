// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { DocPicker } from "../../assets/javascripts/views/sidebar/doc_picker.js";

/** Enough of an element for the walk to the row above. */
class FakeElement {
  /**
   * @param {string} tagName
   * @param {string} [classes]
   * @param {FakeElement[]} [inputs]
   */
  constructor(tagName, classes = "", inputs = []) {
    this.tagName = tagName;
    this.inputs = inputs;
    this.hidden = false;
    this.focused = false;
    /** @type {FakeElement | null} */
    this.previousElementSibling = null;
    /** @type {FakeElement | null} */
    this.nextElementSibling = null;
    this.classList = {
      /** @param {string} name */
      contains: (name) => classes.split(" ").includes(name),
    };
  }

  querySelector() {
    return this.inputs[0] ?? null;
  }

  querySelectorAll() {
    return [...this.inputs];
  }

  focus() {
    this.focused = true;
  }

  blur() {}
}

/**
 * Presses Shift+Tab on the first version of the last row, whose doc comes in
 * several versions. The browser then focuses the row itself.
 *
 * @param {FakeElement[]} rows The rows above it.
 */
const shiftTab = (rows) => {
  const version = new FakeElement("INPUT");
  const row = new FakeElement("DIV", "_list-dir");
  const all = [...rows, row, new FakeElement("DIV", "_list-sub", [version])];
  all.forEach((el, i) => {
    el.previousElementSibling = all[i - 1] ?? null;
    el.nextElementSibling = all[i + 1] ?? null;
  });

  const picker = Object.assign(Object.create(DocPicker.prototype), {
    focusEl: version,
    delay: (/** @type {() => void} */ fn) => fn(),
  });
  picker.onDOMFocus({ target: row });
};

const setup = () => {
  const all = new FakeElement("INPUT");
  const filter = new FakeElement("INPUT");
  const head = new FakeElement("DIV", "_list-picker-head", [all, filter]);
  return { head, filter };
};

test("shift+tab goes to the row above", () => {
  const { head } = setup();
  const css = new FakeElement("LABEL");
  shiftTab([head, css]);
  assert.equal(css.focused, true);
});

test("shift+tab goes to the last version of an expanded row above", () => {
  const { head } = setup();
  const versions = [new FakeElement("INPUT"), new FakeElement("INPUT")];
  shiftTab([
    head,
    new FakeElement("DIV", "_list-dir open"),
    new FakeElement("DIV", "_list-sub", versions),
  ]);
  assert.deepEqual(
    versions.map((input) => input.focused),
    [false, true],
  );
});

// It used to walk past the header and throw.
test("shift+tab goes from the first row to the filter", () => {
  const { head, filter } = setup();
  shiftTab([head]);
  assert.equal(filter.focused, true);
});

// It used to focus the hidden row, which leaves nothing focused.
test("shift+tab skips the rows the filter hides", () => {
  const { head, filter } = setup();
  const css = new FakeElement("LABEL");
  css.hidden = true;
  shiftTab([head, css]);
  assert.equal(css.focused, false);
  assert.equal(filter.focused, true);
});
