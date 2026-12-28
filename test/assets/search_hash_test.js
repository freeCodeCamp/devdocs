// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { Docs } from "../../assets/javascripts/collections/docs.js";
import { $ } from "../../assets/javascripts/lib/util.js";
import { Search } from "../../assets/javascripts/views/search/search.js";
import { SearchScope } from "../../assets/javascripts/views/search/search_scope.js";

// The views are built through `Object.create` rather than constructed: the
// base View constructor resolves its selectors against a real document.
const build = (Klass) => Object.create(Klass.prototype);

test("URL search keeps the first word unless it matches a doc", (t) => {
  let redirect;
  const originalLocation = location;
  const { docs, disabledDocs, router } = app;
  t.after(() => {
    globalThis.location = originalLocation;
    Object.assign(app, { docs, disabledDocs, router });
  });

  globalThis.location = { ...location, assign: (url) => (redirect = url) };
  app.docs = new Docs([{ name: "CSS", slug: "css" }]);
  app.disabledDocs = new Docs([{ name: "Ruby", slug: "ruby" }]);
  app.router = /** @type {any} */ ({
    replaceHash: (hash) => {
      location.hash = hash || "";
    },
  });

  const scope = build(SearchScope);
  scope.input = document.createElement("input");
  scope.init();
  scope.selectDoc = (doc) => (scope.doc = doc);

  location.hash = "#q=background%20color";
  scope.searchUrl();
  assert.equal(build(Search).extractHashValue(), "background color");

  location.hash = "#q=ruby%20%25s";
  scope.searchUrl();
  assert.equal(redirect, "/ruby/#q=%25s");

  location.hash = "#q=css%20background%20color";
  scope.searchUrl();
  assert.equal(scope.name(), "CSS");
  assert.equal(build(Search).extractHashValue(), "background color");
});

test("URL search hash preserves plus signs in a scoped C++ query", () => {
  location.hash = "#q=c++%20std::min";

  const scope = build(SearchScope);
  let replacedHash;
  app.router = /** @type {any} */ ({
    replaceHash: (hash) => {
      replacedHash = hash;
    },
  });

  assert.equal(scope.getHashValue(), "c++");
  assert.equal(scope.extractHashValue(), "c++");
  assert.equal(replacedHash, "#q=std::min");
});

test("URL search hash preserves encoded literal plus signs in the query", () => {
  location.hash = "#q=operator%2B";

  assert.equal(build(Search).getHashValue(), "operator+");
});

test("URL search hash preserves percent signs in a scoped query", () => {
  location.hash = "#q=python%20%25s";

  app.router = /** @type {any} */ ({
    replaceHash: (hash) => {
      location.hash = hash || "";
    },
  });

  assert.equal(build(SearchScope).extractHashValue(), "python");
  assert.equal(build(Search).extractHashValue(), "%s");
});

test("scoped external search includes the documentation name", () => {
  let popupUrl;
  $.popup = (url) => {
    popupUrl = url;
  };

  const search = build(Search);
  search.value = "status";
  search.scope = { name: () => "Git" };
  search.reset = () => {};

  search.externalSearch("https://www.google.com/search?q=");

  assert.equal(popupUrl, "https://www.google.com/search?q=Git%20status");
});
