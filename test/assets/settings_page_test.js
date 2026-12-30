// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { app } from "../../assets/javascripts/app/app.js";
import { SettingsPage } from "../../assets/javascripts/views/content/settings_page.js";
import { Notif } from "../../assets/javascripts/views/misc/notif.js";

const preferences = { theme: "dark", docs: "css/javascript" };
const json = JSON.stringify(preferences);
/** @type {Promise<void> | undefined} */
let finishedReading;

Object.defineProperties(globalThis, {
  HTMLElement: { value: class {} },
  FileReader: {
    value: class {
      /** @type {() => void} */
      onloadend;

      /** @param {File} file */
      readAsText(file) {
        finishedReading = file.text().then((text) => {
          this.result = text;
          this.onloadend();
        });
      }
    },
  },
});

for (const [description, file, expected] of /** @type {const} */ ([
  [
    "imports a JSON backup",
    new File([json], "devdocs.json", { type: "application/json" }),
    true,
  ],
  [
    "imports a JSON backup without a MIME type",
    new File([json], "devdocs.json"),
    true,
  ],
  [
    "imports a JSON backup with a generic MIME type",
    new File([json], "devdocs.JSON", { type: "application/octet-stream" }),
    true,
  ],
  [
    "rejects a text file",
    new File([json], "devdocs.txt", { type: "text/plain" }),
    false,
  ],
  ["rejects malformed JSON", new File(["{broken"], "devdocs.json"), false],
  ["rejects a non-object JSON value", new File(["[]"], "devdocs.json"), false],
])) {
  test(description, async (t) => {
    const invalid = t.mock.method(Notif.prototype, "init0", () => {});
    const imported = t.mock.fn();
    app.settings = /** @type {any} */ ({ import: imported });
    const form = new EventTarget();
    const onImport = t.mock.fn();
    form.addEventListener("import", onImport);
    const input = /** @type {HTMLInputElement} */ (
      /** @type {unknown} */ ({ form })
    );
    finishedReading = undefined;

    Object.create(SettingsPage.prototype).import(file, input);
    await finishedReading;

    assert.deepEqual(
      imported.mock.calls.map((call) => call.arguments),
      expected ? [[preferences]] : [],
    );
    assert.equal(onImport.mock.callCount(), expected ? 1 : 0);
    assert.equal(invalid.mock.callCount(), expected ? 0 : 1);
  });
}
