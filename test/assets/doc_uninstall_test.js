// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { DB } from "../../assets/javascripts/app/db.js";

const setupUnstore = (hasPageStore) => {
  const database = /** @type {any} */ (new DB());
  const doc = { slug: "bun~1.3" };
  const calls = { deleted: /** @type {string | undefined} */ (undefined), cleared: false };
  /** @type {any} */
  let transaction;

  const docsStore = {
    delete: (/** @type {string} */ slug) => {
      calls.deleted = slug;
    },
  };
  const pageStore = {
    clear: () => {
      calls.cleared = true;
    },
  };

  const db = {
    objectStoreNames: {
      contains: (/** @type {string} */ name) => name === doc.slug && hasPageStore,
    },
    transaction: (/** @type {string[]} */ stores) => {
      transaction = {
        stores,
        objectStore: (/** @type {string} */ name) => (name === "docs" ? docsStore : pageStore),
      };
      return transaction;
    },
  };

  database.db = (/** @type {(db: any) => void} */ callback) => callback(db);
  database.cachedDocs = { [doc.slug]: 123 };

  return {
    database,
    doc,
    calls,
    complete: () => transaction.oncomplete(),
    stores: () => transaction.stores,
  };
};

test("unstore removes the installed-doc metadata when the page store is missing", (t) => {
  const { database, doc, calls, complete, stores } = setupUnstore(false);
  let succeeded = 0;
  let failed = 0;

  database.unstore(
    doc,
    () => {
      succeeded++;
    },
    () => {
      failed++;
    },
  );

  assert.deepEqual(stores(), ["docs"]);
  assert.equal(calls.deleted, doc.slug);
  assert.equal(calls.cleared, false);

  complete();

  assert.equal(succeeded, 1);
  assert.equal(failed, 0);
  assert.equal(database.cachedDocs[doc.slug], undefined);
});

test("unstore clears an existing page store", (t) => {
  const { database, doc, calls, complete, stores } = setupUnstore(true);
  let succeeded = 0;

  database.unstore(
    doc,
    () => {
      succeeded++;
    },
    () => {},
  );

  assert.deepEqual(stores(), ["docs", doc.slug]);
  assert.equal(calls.deleted, doc.slug);
  assert.equal(calls.cleared, true);

  complete();
  assert.equal(succeeded, 1);
});
