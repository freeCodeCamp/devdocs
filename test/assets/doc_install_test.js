// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { DB } from "../../assets/javascripts/app/db.js";
import { Doc } from "../../assets/javascripts/models/doc.js";

const css = () => new Doc({ name: "CSS", slug: "css", mtime: 42 });

/**
 * A DB whose transaction the test ends by hand. Like the real one, it fails its
 * pending requests with an AbortError, then fires `abort`, once it is aborted.
 */
const openDB = () => {
  const txn = /** @type {any} */ ({
    error: null,
    aborts: 0,
    pending: 0,
    objectStore: () => ({ clear() {}, add() {}, put() {}, delete() {} }),
    /** Fails a request, the way its error event bubbles up. */
    fail(/** @type {string} */ name) {
      let prevented = false;
      this.onerror({
        target: { error: { name } },
        preventDefault: () => (prevented = true),
      });
      return prevented;
    },
    abort() {
      this.aborts++;
      while (this.pending > 0) {
        this.pending--;
        this.fail("AbortError");
      }
      this.onabort({ target: this });
    },
  });
  const db = /** @type {any} */ (Object.create(DB.prototype));
  db.cachedDocs = {};
  db.db = (/** @type {(db: unknown) => void} */ fn) =>
    fn({ transaction: () => txn });
  app.db = db;
  return { db, txn };
};

/** Collects which callback was called, and how often. */
const outcome = () => {
  /** @type {string[]} */
  const calls = [];
  return {
    calls,
    onSuccess: () => calls.push("success"),
    onError: () => calls.push("error"),
  };
};

const operations = {
  store: (db, { onSuccess, onError }) =>
    db.store(css(), { index: "", a: "" }, 42, onSuccess, onError),
  unstore: (db, { onSuccess, onError }) =>
    db.unstore(css(), onSuccess, onError),
};

for (const [name, run] of Object.entries(operations)) {
  test(`${name} reports a transaction the browser aborted`, () => {
    const { db, txn } = openDB();
    const result = outcome();
    run(db, result);

    // What running out of space looks like: no request fails beforehand.
    txn.error = { name: "QuotaExceededError" };
    txn.onabort({ target: txn });

    assert.deepEqual(result.calls, ["error"]);
    assert.deepEqual(db.cachedDocs, {});
  });

  test(`${name} rolls back and reports once when requests fail`, () => {
    const { db, txn } = openDB();
    const result = outcome();
    run(db, result);

    txn.pending = 2;
    assert.ok(txn.fail("UnknownError"), "the error should have been handled");

    assert.equal(txn.aborts, 1);
    assert.deepEqual(result.calls, ["error"]);
  });

  test(`${name} succeeds once the transaction completes`, () => {
    const { db, txn } = openDB();
    const result = outcome();
    run(db, result);

    txn.oncomplete();

    assert.equal(txn.aborts, 0);
    assert.deepEqual(result.calls, ["success"]);
  });
}
