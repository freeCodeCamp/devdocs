// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import {
  MAX_ENTRIES,
  MIN_HEADINGS,
  selectTocHeadings,
  tocHtml,
  tocId,
} from "../../assets/javascripts/lib/toc.js";

/** @param {number[]} levels */
const headingsAt = (levels) =>
  levels.map((level, i) => ({ level, text: `Heading ${i}` }));

/** @param {{ level: number }[]} headings */
const levelsOf = (headings) => headings.map((heading) => heading.level);

test("lists the top level and the one below it", () => {
  const headings = headingsAt([2, 3, 4, 3, 2, 3]);
  assert.deepEqual(levelsOf(selectTocHeadings(headings)), [2, 3, 3, 2, 3]);
});

test("takes the levels from the page rather than assuming <h2>", () => {
  // Node's pages start their sections at <h3>.
  const headings = headingsAt([3, 4, 5, 4, 3, 4]);
  assert.deepEqual(levelsOf(selectTocHeadings(headings)), [3, 4, 4, 3, 4]);
});

test("skips a level the page doesn't use", () => {
  const headings = headingsAt([2, 4, 4, 2]);
  assert.deepEqual(levelsOf(selectTocHeadings(headings)), [2, 4, 4, 2]);
});

test("keeps to the top level when both would make the table too long", () => {
  const levels = [];
  for (let i = 0; i < 5; i++) {
    levels.push(2, ...Array(MAX_ENTRIES / 5).fill(3));
  }
  const picked = selectTocHeadings(headingsAt(levels));
  assert.deepEqual(levelsOf(picked), [2, 2, 2, 2, 2]);
});

test("lists the sections under a lone title when both levels are too many", () => {
  const levels = [2, ...Array(MAX_ENTRIES).fill(3)];
  const picked = selectTocHeadings(headingsAt(levels));
  assert.equal(picked.length, MAX_ENTRIES);
  assert.ok(picked.every((heading) => heading.level === 3));
});

test("lists both levels up to the limit", () => {
  const levels = [2, ...Array(MAX_ENTRIES - 1).fill(3)];
  assert.equal(selectTocHeadings(headingsAt(levels)).length, MAX_ENTRIES);
});

test("leaves short pages without a table", () => {
  assert.deepEqual(selectTocHeadings([]), []);
  assert.deepEqual(
    selectTocHeadings(headingsAt(Array(MIN_HEADINGS - 1).fill(2))),
    [],
  );
  assert.equal(
    selectTocHeadings(headingsAt(Array(MIN_HEADINGS).fill(2))).length,
    MIN_HEADINGS,
  );
});

test("returns the headings it was given, extra fields included", () => {
  const headings = headingsAt([2, 2, 2]).map((heading, i) => ({
    ...heading,
    el: i,
  }));
  assert.deepEqual(
    selectTocHeadings(headings).map((heading) => heading.el),
    [0, 1, 2],
  );
});

test("makes ids that don't clash with the page's", () => {
  const taken = new Set(["_toc-synopsis"]);
  assert.equal(tocId("Synopsis", taken), "_toc-synopsis-2");
  assert.equal(tocId("Synopsis", taken), "_toc-synopsis-3");
  assert.equal(tocId("Return Value", taken), "_toc-return-value");
  assert.ok(taken.has("_toc-return-value"));
});

test("keeps letters beyond ASCII in ids and names empty ones", () => {
  const taken = new Set();
  assert.equal(tocId("  Ämne: Översikt ", taken), "_toc-ämne-översikt");
  assert.equal(tocId("???", taken), "_toc-section");
});

test("renders nothing for no headings", () => {
  assert.equal(tocHtml([]), "");
});

test("renders a link per heading, nesting the lower level", () => {
  const html = tocHtml([
    { level: 3, text: "Usage", id: "usage" },
    { level: 4, text: "Options", id: "usage-options" },
  ]);
  assert.match(
    html,
    /^<details class="_toc _page-toc" open><summary class="_toc-title">/,
  );
  assert.match(
    html,
    /<li class="_toc-item"><a href="#usage" class="_toc-link">Usage<\/a><\/li>/,
  );
  assert.match(
    html,
    /<li class="_toc-item _toc-sub"><a href="#usage-options" class="_toc-link">Options<\/a><\/li>/,
  );
});

test("escapes heading text and ids", () => {
  const html = tocHtml([
    { level: 2, text: "<img src=x onerror=alert(1)>", id: 'a"b c' },
  ]);
  assert.ok(!html.includes("<img"));
  assert.match(html, /&lt;img src=x onerror=alert\(1\)&gt;/);
  assert.match(html, /href="#a%22b%20c"/);
});

test("starts folded when the table was collapsed", () => {
  const html = tocHtml([{ level: 2, text: "Usage", id: "usage" }], true);
  assert.match(html, /^<details class="_toc _page-toc"><summary/);
});
