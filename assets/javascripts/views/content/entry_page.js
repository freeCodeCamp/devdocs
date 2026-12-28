// @ts-check

import { app } from "../../app/app.js";
import { config } from "../../app/config.js";
import { setFaviconForDoc } from "../../lib/favicon.js";
import { selectTocHeadings, tocHtml, tocId } from "../../lib/toc.js";
import { $ } from "../../lib/util.js";
import { Notice } from "../misc/notice.js";
import { BasePage } from "../pages/base.js";
import { HiddenPage } from "../pages/hidden.js";
import { JqueryPage } from "../pages/jquery.js";
import { RdocPage } from "../pages/rdoc.js";
import { SqlitePage } from "../pages/sqlite.js";
import { SupportTablesPage } from "../pages/support_tables.js";
import { View } from "../view.js";
/** @import { Context } from "../../lib/page.js" */

/**
 * An entry's page.
 *
 * The HTML comes from the offline database when the doc is installed and from
 * the network otherwise. A few docs need their own handling once rendered,
 * which is what the sub-view classes in views/pages are for. Recently viewed
 * pages are kept in memory so that going back doesn't refetch them.
 */
/**
 * The doc-type-specific page views, by the name `subViewClass` derives from
 * the doc's type. These used to be found on the global view registry; listing
 * them keeps the modules reachable from the import graph.
 */
const TYPE_PAGES = { JqueryPage, RdocPage, SqlitePage, SupportTablesPage };

export class EntryPage extends View {
  static className = "_page";
  static errorClass = "_page-error";

  static events = { click: "onClick" };

  static shortcuts = {
    altC: "onAltC",
    altO: "onAltO",
  };

  static routes = { before: "beforeRoute" };

  static LINKS = {
    home: "Homepage",
    code: "Source code",
  };

  /** @inheritdoc */
  init() {
    this.cacheMap = {};
    this.cacheStack = [];
    // "toggle" doesn't bubble, and cached pages come back as new elements, so
    // the table's state is caught on the way down instead.
    this.el.addEventListener(
      "toggle",
      (event) => this.onTocToggle(event),
      true,
    );
  }

  /**
   * Remembers whether the table of contents was folded, for the next page.
   *
   * @param {Event} event
   */
  onTocToggle(event) {
    const toc = /** @type {HTMLElement} */ (event.target);
    if (toc.matches?.("._page-toc")) {
      app.settings.set(
        "tocCollapsed",
        !(/** @type {HTMLDetailsElement} */ (toc).open),
      );
    }
  }

  /** Also abandons any page still loading. */
  deactivate() {
    if (super.deactivate()) {
      this.hideTransientNotice();
      this.empty();
      this.entry = null;
    }
  }

  /** Announces that a page is on its way. */
  loading() {
    this.empty();
    this.trigger("loading");
  }

  /**
   * @param {string} content The entry's HTML.
   * @param {boolean} [fromCache] Whether it came from the in-memory cache,
   *   in which case it has already been prepared.
   */
  render(content, fromCache) {
    if (content == null) {
      content = "";
    }
    if (fromCache == null) {
      fromCache = false;
    }
    if (!this.activated) {
      return;
    }
    this.empty();
    this.subview = new (this.subViewClass())(this.el, this.entry);

    $.batchUpdate(this.el, () => {
      this.subview.render(content, fromCache);
      if (!fromCache) {
        this.addCopyButtons();
        this.addToc();
      } else {
        // The cached copy keeps the state the table had then.
        const toc = /** @type {HTMLDetailsElement | null} */ (
          this.find("._page-toc")
        );
        if (toc) {
          toc.open = !app.settings.get("tocCollapsed");
        }
      }
    });

    if (app.disabledDocs.findBy("slug", this.entry.doc.slug)) {
      this.hiddenView = new HiddenPage(this.el, this.entry);
    }

    setFaviconForDoc(this.entry.doc);
    this.delay(this.polyfillMathML);
    this.trigger("loaded");
  }

  /** Adds a copy button to each code block. */
  addCopyButtons() {
    if (!this.copyButton) {
      this.copyButton = document.createElement("button");
      this.copyButton.innerHTML = '<svg><use xlink:href="#icon-copy"/></svg>';
      this.copyButton.type = "button";
      this.copyButton.className = "_pre-clip";
      this.copyButton.title = "Copy to clipboard";
      this.copyButton.setAttribute("aria-label", "Copy to clipboard");
    }
    for (var el of this.findAllByTag("pre")) {
      el.appendChild(this.copyButton.cloneNode(true));
    }
  }

  /**
   * Lists the page's sections at its top when it has enough of them. Headings
   * without an anchor get one, so that every entry can be linked to.
   */
  addToc() {
    const headings = [];
    for (const el of this.findAll("h2, h3, h4, h5, h6")) {
      // Notes, warnings and tables have headings of their own that aren't
      // sections of the page (PostgreSQL's "Note" and "Caution", for one).
      if (
        /** @type {HTMLElement} */ (el).hidden ||
        el.closest("._toc, blockquote, aside, table")
      ) {
        continue;
      }
      // Some docs keep a permalink sign at the end of the heading.
      const text = el.textContent
        .replace(/\s+/g, " ")
        .trim()
        .replace(/\s+¶$/, "");
      if (text) {
        headings.push({ level: Number(el.tagName[1]), text, el });
      }
    }

    const picked = selectTocHeadings(headings);
    if (picked.length === 0) {
      return;
    }

    const taken = new Set(Array.from(this.findAll("[id]"), (el) => el.id));
    const items = picked.map((heading) => {
      let id = this.headingAnchor(heading.el);
      if (!id) {
        id = heading.el.id = tocId(heading.text, taken);
      }
      return { level: heading.level, text: heading.text, id };
    });

    const html = tocHtml(items, !!app.settings.get("tocCollapsed"));

    // After the page's title, so that it still comes first on narrow screens
    // where the table spans the width of the page.
    const title = this.find("h1");
    if (title) {
      title.insertAdjacentHTML("afterend", html);
    } else {
      this.el.insertAdjacentHTML("afterbegin", html);
    }
  }

  /**
   * Docs mark a section in different ways: an id on the heading, an empty
   * anchor inside it or just before it, or an id on the section it opens.
   *
   * @param {Element} heading
   * @returns {string} The id that brings the heading into view, or `""`.
   */
  headingAnchor(heading) {
    if (heading.id) {
      return heading.id;
    }

    const inner = heading.querySelector(":scope > a[id], :scope > [id]:empty");
    if (inner) {
      return inner.id;
    }

    const previous = heading.previousElementSibling;
    if (previous?.id && previous.matches(":empty")) {
      return previous.id;
    }

    const parent = heading.parentElement;
    if (
      parent &&
      parent !== this.el &&
      parent.id &&
      parent.querySelector("h1, h2, h3, h4, h5, h6") === heading
    ) {
      return parent.id;
    }

    return "";
  }

  /** Loads the MathML stylesheet, for browsers that don't render it natively. */
  polyfillMathML() {
    if (
      window.supportsMathML !== false ||
      !!this.polyfilledMathML ||
      !this.findByTag("math")
    ) {
      return;
    }
    this.polyfilledMathML = true;
    $.append(
      document.head,
      `<link rel="stylesheet" href="${config.mathml_stylesheet}">`,
    );
  }

  /**
   * @param {string} content
   * @returns {string} The HTML with the doc's own fixes applied.
   */
  prepareContent(content) {
    if (!this.entry.isIndex() || !this.entry.doc.links) {
      return content;
    }

    const links = Object.entries(this.entry.doc.links).map(([link, url]) => {
      return `<a href="${url}" class="_links-link">${EntryPage.LINKS[link]}</a>`;
    });

    return `<p class="_links">${links.join("")}</p>${content}`;
  }

  /** Also tears down the doc's sub-view. */
  empty() {
    if (this.subview != null) {
      this.subview.deactivate();
    }
    this.subview = null;

    if (this.hiddenView != null) {
      this.hiddenView.deactivate();
    }
    this.hiddenView = null;

    this.resetClass();
    super.empty();
  }

  /** @returns {typeof BasePage | undefined} The views/pages class this doc needs. */
  subViewClass() {
    // doc.type is optional (e.g. the Q documentation has none).
    const type = this.entry.doc.type;
    return (type && TYPE_PAGES[`${$.classify(type)}Page`]) || BasePage;
  }

  /** @returns {string} */
  getTitle() {
    return (
      this.entry.doc.fullName +
      (this.entry.isIndex() ? " documentation" : ` / ${this.entry.name}`)
    );
  }

  /** Abandons a page still in flight when the route changes. */
  beforeRoute() {
    this.cache();
    this.abort();
  }

  /** @param {Context} context */
  onRoute(context) {
    const isSameFile = context.entry.filePath() === this.entry?.filePath?.();
    this.entry = context.entry;
    if (!isSameFile) {
      this.restore() || this.load();
    }
  }

  /**
   * Fetches the entry's page, from the offline database or the network.
   *
   * @type {{ abort: () => void } | null}
   */
  xhr;

  /** Fetches the entry's page, from the offline database or the network. */
  load() {
    this.loading();
    this.xhr = this.entry.loadFile(
      (response) => this.onSuccess(response),
      () => this.onError(),
    );
  }

  /** Cancels the request in flight, if any. */
  abort() {
    if (this.xhr) {
      this.xhr.abort();
      this.xhr = this.entry = null;
    }
  }

  /** @param {string} response The entry's HTML. */
  onSuccess(response) {
    if (!this.activated) {
      return;
    }
    this.xhr = null;
    this.render(this.prepareContent(response));
  }

  /** Shows the load error in place of the page. */
  onError() {
    this.xhr = null;
    this.render(this.tmpl("pageLoadError"));
    this.resetClass();
    this.addClass(this.statics().errorClass);
    if (app.serviceWorker != null) {
      app.serviceWorker.update();
    }
  }

  /**
   * Keeps the rendered page in memory, evicting the oldest. The load error is
   * left out, so that coming back to the entry tries to load it again.
   */
  cache() {
    let path;
    if (
      this.xhr ||
      !this.entry ||
      this.hasClass(this.statics().errorClass) ||
      this.cacheMap[(path = this.entry.filePath())]
    ) {
      return;
    }

    this.cacheMap[path] = this.el.innerHTML;
    this.cacheStack.push(path);

    while (this.cacheStack.length > config.history_cache_size) {
      delete this.cacheMap[this.cacheStack.shift()];
    }
  }

  /** @returns {boolean | undefined} `true` when the page came from memory. */
  restore() {
    const path = this.entry.filePath();
    if (this.cacheMap[[path]]) {
      this.render(this.cacheMap[path], true);
      return true;
    }
  }

  /** @param {ViewMouseEvent} event */
  onClick(event) {
    const target = $.eventTarget(event);
    if (target.hasAttribute("data-retry")) {
      $.stopEvent(event);
      this.load();
    } else if (target.classList.contains("_pre-clip")) {
      $.stopEvent(event);
      navigator.clipboard.writeText(target.parentNode.textContent).then(
        () => target.classList.add("_pre-clip-success"),
        () => target.classList.add("_pre-clip-error"),
      );
      setTimeout(() => (target.className = "_pre-clip"), 2000);
    }
  }

  /** @returns {HTMLAnchorElement | undefined} The link to the entry on the documentation's own site. */
  originalLink() {
    // The attribution is appended last but may be followed by other elements,
    // so match on the last attribution rather than on its sibling position.
    const links = /** @type {NodeListOf<HTMLAnchorElement>} */ (
      this.findAll("._attribution ._attribution-link")
    );
    return links[links.length - 1];
  }

  /** Copies the original page's link. */
  onAltC() {
    const link = this.originalLink();
    if (!link) {
      this.showTransientNotice("noOriginalLink");
      return;
    }
    if (!navigator.clipboard) {
      this.showTransientNotice("copyFailed");
      return;
    }
    navigator.clipboard.writeText(link.href + location.hash).catch(() => {
      // The rejection may arrive after the user navigated away. This view is
      // reused across entries, so only report the failure while the page that
      // was copied from is still the one on screen.
      if (this.activated && link.isConnected) {
        this.showTransientNotice("copyFailed");
      }
    });
  }

  /** Opens the original page. */
  onAltO() {
    const link = this.originalLink();
    if (!link) {
      this.showTransientNotice("noOriginalLink");
      return;
    }
    this.delay(() => $.popup(link.href + location.hash));
  }

  /** @param {string} type Names the notice template to show. */
  showTransientNotice(type) {
    this.hideTransientNotice();
    this.transientNotice = new Notice(type);
    // Persistent notices (single doc, disabled doc) share the same bounds and
    // z-index, so raise this one to keep it visible while it's shown.
    this.transientNotice.addClass("_notice-transient");
    this.transientNoticeTimer = this.delay(this.hideTransientNotice, 3000);
  }

  /** Takes the notice back off. */
  hideTransientNotice() {
    if (!this.transientNotice) {
      return;
    }
    clearTimeout(this.transientNoticeTimer);
    this.transientNotice.deactivate();
    this.transientNotice = null;
    this.transientNoticeTimer = null;
  }
}
