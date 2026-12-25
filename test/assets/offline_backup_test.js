// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { OfflineBackup } from "../../assets/javascripts/app/offline_backup.js";
import { Docs } from "../../assets/javascripts/collections/docs.js";
import { Doc } from "../../assets/javascripts/models/doc.js";

const INDEX = { entries: [], types: [] };

const css = () => new Doc({ name: "CSS", slug: "css", mtime: 42 });
const html = () => new Doc({ name: "HTML", slug: "html", mtime: 80 });

test("export skips uninstalled docs and keeps the index for the stored build", async () => {
  const first = css();
  const missing = html();
  const last = new Doc({ name: "JavaScript", slug: "javascript", mtime: 99 });
  /** @type {unknown[]} */
  const reads = [];
  /** @type {unknown[]} */
  const progress = [];
  app.db = /** @type {any} */ ({
    dump(doc, callback) {
      reads.push(["dump", doc.slug]);
      if (doc === missing) return callback(null);
      // The installed data can be older than the manifest's current mtime.
      callback({ mtime: doc.mtime - 1, data: { index: `<h1>${doc.name}</h1>` } });
    },
    loadIndex(doc, mtime, callback) {
      reads.push(["index", doc.slug, mtime]);
      callback(doc === first ? INDEX : undefined);
    },
  });

  const backup = new OfflineBackup();
  const { blob, count } = await new Promise((resolve, reject) =>
    backup.export(
      [first, missing, last],
      (doc, i, total) => progress.push([doc, i, total]),
      (blob, count) => resolve({ blob, count }),
      reject,
    ),
  );

  assert.equal(count, 2);
  assert.equal(blob.type, "application/json");
  const data = JSON.parse(await blob.text());
  assert.equal(data.type, OfflineBackup.TYPE);
  assert.equal(data.version, OfflineBackup.VERSION);
  assert.match(data.date, /^\d{4}-\d\d-\d\dT/);
  assert.deepEqual(data.docs, [
    { slug: "css", mtime: 41, db: { index: "<h1>CSS</h1>" }, index: INDEX },
    { slug: "javascript", mtime: 98, db: { index: "<h1>JavaScript</h1>" } },
  ]);
  assert.deepEqual(reads, [
    ["dump", "css"],
    ["index", "css", 41],
    ["dump", "html"],
    ["dump", "javascript"],
    ["index", "javascript", 98],
  ]);
  assert.deepEqual(progress, [[first, 1, 3], [missing, 2, 3], [last, 3, 3]]);
});

test("export reports empty rather than creating an empty backup", async () => {
  app.db = /** @type {any} */ ({
    dump(_doc, callback) {
      callback(null);
    },
    loadIndex() {
      assert.fail("an uninstalled doc must not load an index");
    },
  });

  const reason = await new Promise((resolve) =>
    new OfflineBackup().export(
      [css()],
      () => {},
      () => assert.fail("an empty backup must not succeed"),
      resolve,
    ),
  );
  assert.equal(reason, "empty");
});

test("import skips unusable and unknown entries without wiping installed docs", async () => {
  const installed = css();
  const disabled = html();
  const failed = new Doc({ name: "JavaScript", slug: "javascript", mtime: 99 });
  app.docs = new Docs([installed, failed]);
  app.disabledDocs = new Docs([disabled]);
  /** @type {unknown[]} */
  const calls = [];
  /** @type {unknown[]} */
  const progress = [];
  app.saveDocs = async () => {
    calls.push("saveDocs");
  };
  app.db = /** @type {any} */ ({
    store(doc, pages, mtime, success, error) {
      assert.ok(app.docs.contains(doc), "the doc must be enabled before storing");
      calls.push(["store", doc.slug, mtime, pages]);
      if (doc === failed) error();
      else success();
    },
    storeIndex(doc, mtime, index) {
      calls.push(["index", doc.slug, mtime, index]);
    },
  });

  const cssPages = { index: "<h1>CSS</h1>" };
  const htmlPages = { index: "<h1>HTML</h1>" };
  const jsPages = { index: "<h1>JavaScript</h1>" };
  const summary = await new Promise((resolve, reject) =>
    new OfflineBackup().importDocs(
      [
        // A broken entry for an already installed doc must not overwrite it.
        { slug: "css", mtime: 42, db: { index: "" } },
        { slug: "unknown", mtime: 1, db: cssPages },
        null,
        { slug: "html", mtime: 79, db: htmlPages, index: INDEX },
        { slug: "javascript", mtime: 98, db: jsPages, index: INDEX },
        { slug: "css", mtime: 41, db: cssPages, index: { entries: [] } },
      ],
      (doc, i, total) => progress.push([doc, i, total]),
      resolve,
      reject,
    ),
  );

  assert.deepEqual(summary, {
    docs: [disabled, installed],
    skipped: ["css", "unknown", "?"],
    failed: ["javascript"],
    enabled: 1,
  });
  assert.deepEqual(calls, [
    "saveDocs",
    ["store", "html", 79, htmlPages],
    ["index", "html", 79, INDEX],
    ["store", "javascript", 98, jsPages],
    ["store", "css", 41, cssPages],
  ]);
  assert.deepEqual(progress, [[disabled, 1, 3], [failed, 2, 3], [installed, 3, 3]]);
  assert.equal(app.disabledDocs.contains(disabled), false);
});

test("import rejects a backup with no usable entries before updating storage", () => {
  const doc = css();
  app.docs = new Docs([doc]);
  app.disabledDocs = new Docs([html()]);
  app.saveDocs = () => assert.fail("no doc should be enabled");
  app.db = /** @type {any} */ ({
    store() {
      assert.fail("no doc should be overwritten");
    },
  });

  /** @type {unknown[]} */
  const errors = [];
  new OfflineBackup().importDocs(
    [
      { slug: "css", mtime: -1, db: { index: "page" } },
      { slug: "html", mtime: 79, db: [] },
      { slug: "unknown", mtime: 5, db: { index: "page" } },
    ],
    () => assert.fail("no progress for unusable entries"),
    () => assert.fail("no imported docs"),
    (reason, skipped) => errors.push([reason, skipped]),
  );
  assert.deepEqual(errors, [["unknown", ["css", "html", "unknown"]]]);
  assert.deepEqual(app.docs.all(), [doc]);
  assert.equal(app.disabledDocs.size(), 1);
});
