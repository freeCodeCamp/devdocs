// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { DocList } from "../../assets/javascripts/views/sidebar/doc_list.js";

/**
 * Replaces a global the modules read directly.
 *
 * @param {string} name
 * @param {unknown} value
 */
const define = (name, value) =>
  Object.defineProperty(globalThis, name, {
    value,
    writable: true,
    configurable: true,
  });

/** Enough of an element for a sidebar row and the type list built under it. */
class FakeElement {
  /**
   * @param {string} [className]
   * @param {Record<string, string>} [attrs]
   */
  constructor(className = "", attrs = {}) {
    this.attrs = attrs;
    this.className = className;
    this.innerHTML = "";
    /** @type {FakeElement[]} */
    this.childNodes = [];
    /** @type {FakeElement | null} */
    this.parentNode = null;
    const classes = () => this.className.split(" ").filter(Boolean);
    this.classList = {
      /** @param {string} name */
      add: (name) => {
        this.className = [...new Set([...classes(), name])].join(" ");
      },
      /** @param {string} name */
      remove: (name) => {
        this.className = classes()
          .filter((other) => other !== name)
          .join(" ");
      },
      /** @param {string} name */
      contains: (name) => classes().includes(name),
    };
  }

  /** @param {string} name */
  getAttribute(name) {
    return this.attrs[name] ?? null;
  }

  /**
   * @param {string} name
   * @param {string} value
   */
  setAttribute(name, value) {
    this.attrs[name] = value;
  }

  /** @param {FakeElement} child */
  appendChild(child) {
    child.parentNode = this;
    this.childNodes.push(child);
  }

  /**
   * @param {FakeElement} child
   * @param {FakeElement} reference
   */
  insertBefore(child, reference) {
    child.parentNode = this;
    this.childNodes.splice(this.childNodes.indexOf(reference), 0, child);
  }

  /** @param {FakeElement} child */
  removeChild(child) {
    child.parentNode = null;
    this.childNodes.splice(this.childNodes.indexOf(child), 1);
  }

  /**
   * @param {string} _position
   * @param {string} html
   */
  insertAdjacentHTML(_position, html) {
    this.innerHTML += html;
  }

  addEventListener() {}

  removeEventListener() {}

  get firstChild() {
    return this.childNodes[0] ?? null;
  }

  get nextSibling() {
    const siblings = this.parentNode?.childNodes ?? [];
    return siblings[siblings.indexOf(this) + 1] ?? null;
  }
}

/**
 * The sidebar with the latest version of Node.js enabled and its older
 * versions disabled. The heading that groups the disabled versions carries
 * the slug of the latest version, as the template renders it.
 */
const setup = () => {
  define("HTMLElement", FakeElement);
  define("document", {
    ...document,
    createElement: () => new FakeElement(),
  });
  app.settings = /** @type {any} */ ({ get: () => undefined });

  const node = {
    slug: "node",
    types: { isEmpty: () => true },
    entries: { all: () => [] },
  };
  app.docs = /** @type {any} */ ({
    findBy: (/** @type {string} */ attr, /** @type {unknown} */ value) =>
      /** @type {Record<string, unknown>} */ (node)[attr] === value
        ? node
        : undefined,
  });

  const sidebar = new FakeElement("_list");
  const enabledRow = new FakeElement("_list-item _icon-node _list-dir", {
    "data-slug": "node",
  });
  const disabledHeading = new FakeElement(
    "_list-item _list-dir _icon-node _list-disabled",
    { "data-slug": "node" },
  );
  sidebar.appendChild(enabledRow);
  sidebar.appendChild(disabledHeading);

  const docList = /** @type {DocList} */ (Object.create(DocList.prototype));
  docList.lists = {};

  return { docList, sidebar, enabledRow, disabledHeading };
};

/** @param {FakeElement} target */
const event = (target) =>
  /** @type {any} */ ({
    target,
    preventDefault() {},
    stopPropagation() {},
    stopImmediatePropagation() {},
  });

test("expanding a doc builds its types right under it", () => {
  const { docList, sidebar, enabledRow } = setup();

  docList.onOpen(event(enabledRow));

  assert.deepEqual(Object.keys(docList.lists), ["node"]);
  assert.equal(sidebar.childNodes[1], docList.lists.node.el);
});

// The heading only folds the disabled versions rendered under it. Building
// the enabled doc's types there left nothing to show when the doc itself was
// expanded afterwards (#2075).
test("expanding the disabled versions doesn't build the enabled doc's types", () => {
  const { docList, sidebar, enabledRow, disabledHeading } = setup();

  docList.onOpen(event(disabledHeading));

  assert.deepEqual(Object.keys(docList.lists), []);
  assert.deepEqual(sidebar.childNodes, [enabledRow, disabledHeading]);
});

test("collapsing the disabled versions keeps the enabled doc's types", () => {
  const { docList, sidebar, enabledRow, disabledHeading } = setup();
  docList.onOpen(event(enabledRow));
  const types = docList.lists.node.el;

  docList.onClose(event(disabledHeading));

  assert.deepEqual(Object.keys(docList.lists), ["node"]);
  assert.equal(sidebar.childNodes[1], types);
});

test("collapsing a doc throws its types away", () => {
  const { docList, sidebar, enabledRow, disabledHeading } = setup();
  docList.onOpen(event(enabledRow));

  docList.onClose(event(enabledRow));

  assert.deepEqual(Object.keys(docList.lists), []);
  assert.deepEqual(sidebar.childNodes, [enabledRow, disabledHeading]);
});
