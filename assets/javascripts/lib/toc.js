// @ts-check

import { $ } from "./util.js";

/**
 * The table of contents shown at the top of a long page.
 *
 * The sidebar lists a doc's entries, but a single page often has many more
 * sections than entries. The table lists the page's top heading level and,
 * when the table stays short enough, the level below it. Docs don't agree on
 * where their sections start (Node's start at `<h3>`), so the levels are taken
 * from the page rather than fixed.
 */

/**
 * @typedef {object} TocHeading
 * @property {number} level 2 for `<h2>`, and so on.
 * @property {string} text
 */

/** Pages with fewer sections than this are short enough without a table. */
export const MIN_HEADINGS = 3;

/** Past this many entries, the table only lists the top level. */
export const MAX_ENTRIES = 40;

/**
 * @template {TocHeading} T
 * @param {T[]} headings The page's headings, in document order.
 * @returns {T[]} The ones to list, or none when the page doesn't need a table.
 */
export function selectTocHeadings(headings) {
  if (headings.length === 0) {
    return [];
  }

  const top = Math.min(...headings.map((heading) => heading.level));
  const below = headings
    .map((heading) => heading.level)
    .filter((level) => level > top);
  const next = below.length > 0 ? Math.min(...below) : top;

  let picked = headings.filter(
    (heading) => heading.level === top || heading.level === next,
  );
  if (picked.length > MAX_ENTRIES) {
    picked = headings.filter((heading) => heading.level === top);
    // A lone title over many sections: the sections are what to list.
    if (picked.length < MIN_HEADINGS) {
      picked = headings.filter((heading) => heading.level === next);
    }
  }
  return picked.length >= MIN_HEADINGS ? picked : [];
}

/**
 * @param {string} text A heading's text.
 * @param {Set<string>} taken The ids already used on the page. The new one is
 *   added to it.
 * @returns {string} An id for a heading that has no anchor of its own.
 */
export function tocId(text, taken) {
  const slug =
    text
      .toLowerCase()
      .replace(/[^\p{L}\p{N}]+/gu, "-")
      .replace(/^-+|-+$/g, "") || "section";
  let id = `_toc-${slug}`;
  for (let n = 2; taken.has(id); n++) {
    id = `_toc-${slug}-${n}`;
  }
  taken.add(id);
  return id;
}

/**
 * @param {(TocHeading & { id: string })[]} headings As picked by
 *   `selectTocHeadings`, each with the id its link points to.
 * @param {boolean} [collapsed] Whether the table starts out folded away.
 * @returns {string} The table's HTML, or `""` when there is nothing to list.
 */
export function tocHtml(headings, collapsed = false) {
  if (headings.length === 0) {
    return "";
  }

  const top = Math.min(...headings.map((heading) => heading.level));
  const items = headings.map(
    (heading) =>
      `<li class="_toc-item${heading.level > top ? " _toc-sub" : ""}">` +
      `<a href="#${$.escape(encodeURIComponent(heading.id))}" class="_toc-link">` +
      `${$.escape(heading.text)}</a></li>`,
  );

  // A <details>, so that the table folds away without any script; the page
  // remembers whether it was folded (see EntryPage).
  return (
    `<details class="_toc _page-toc"${collapsed ? "" : " open"}>` +
    // Not a heading: docs style their own headings, and this isn't a section.
    '<summary class="_toc-title">Table of Contents</summary>' +
    '<nav aria-label="Table of Contents">' +
    `<ul class="_toc-list">${items.join("")}</ul></nav></details>`
  );
}
