// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { page } from "../../assets/javascripts/lib/page.js";

/**
 * Replaces a global that the module reads directly. `location` is getter-only
 * on the Node global, so it has to be defined rather than assigned.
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

// `page.replace` runs on every navigation and on boot, by way of
// `app.start` -> `router.start` -> `page.start`. It used to cache the
// canonical link element on `this`, which was the global object while the
// assets were one concatenated script; as a module it is undefined, and the
// whole app failed to boot on a TypeError. Exercise the path rather than
// trusting that the modules merely parse.
test("navigating points the canonical link at the current path", () => {
  const link = {
    /** @type {Record<string, string>} */ attrs: {},
    /** @param {string} k @param {string} v */
    setAttribute(k, v) {
      this.attrs[k] = v;
    },
  };

  Object.defineProperty(globalThis.document, "head", {
    value: {
      querySelector: (/** @type {string} */ selector) =>
        selector === 'link[rel="canonical"]' ? link : null,
    },
    writable: true,
    configurable: true,
  });
  define("location", {
    hash: "",
    href: "https://devdocs.io/css/",
    host: "devdocs.io",
    pathname: "/css/",
    search: "",
  });
  define("history", { replaceState() {}, pushState() {} });

  page.replace("/css/", null, true, true);

  assert.equal(link.attrs.href, "https://devdocs.io/css/");
});

test("only intercepts clicks on links with the same origin", (t) => {
  const link = Object.assign(new EventTarget(), {
    tagName: "A",
    target: "",
    href: "",
  });
  define("addEventListener", link.addEventListener.bind(link));
  define("removeEventListener", link.removeEventListener.bind(link));
  define("SVGAnimatedString", class {});
  define("location", new URL("https://devdocs.io/css/"));
  define("history", { replaceState() {}, pushState() {} });
  define("document", {
    ...document,
    head: { querySelector: () => ({ setAttribute() {} }) },
  });

  page.start();
  t.after(() => page.stop());

  const intercepted = (/** @type {string} */ href) => {
    link.href = href;
    const click = new Event("click", { cancelable: true });
    Object.defineProperty(click, "which", { value: 1 });
    link.dispatchEvent(click);
    return click.defaultPrevented;
  };

  assert.equal(intercepted("https://devdocs.io:8443/docs"), false);
  assert.equal(intercepted("https://devdocs.io.example.org/docs"), false);
  assert.equal(intercepted("https://devdocs.io/javascript/"), true);
});
