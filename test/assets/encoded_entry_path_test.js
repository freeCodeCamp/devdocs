// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { config } from "../../assets/javascripts/app/config.js";
import { Doc } from "../../assets/javascripts/models/doc.js";

const makeGodotDoc = () =>
  new Doc({
    name: "Godot",
    slug: "godot~4.2",
    mtime: 1722157192,
    entries: [
      {
        name: "@GDScript",
        path: "classes/class_%40gdscript",
        type: "@GDScript",
      },
      {
        name: "@GDScript.@export()",
        path: "classes/class_%40gdscript#class-gdscript-annotation-export",
        type: "@GDScript",
      },
    ],
  });

test("finds percent-encoded entries after the router decodes the path", () => {
  const doc = makeGodotDoc();

  const classEntry = doc.findEntryByPathAndHash("classes/class_@gdscript");
  assert.equal(classEntry?.path, "classes/class_%40gdscript");

  const exportEntry = doc.findEntryByPathAndHash(
    "classes/class_@gdscript",
    "class-gdscript-annotation-export",
  );
  assert.equal(
    exportEntry?.path,
    "classes/class_%40gdscript#class-gdscript-annotation-export",
  );

  // Unknown anchor on a percent-encoded page still falls back to the page entry.
  const fallbackEntry = doc.findEntryByPathAndHash(
    "classes/class_@gdscript",
    "unknown-heading",
  );
  assert.equal(fallbackEntry?.path, "classes/class_%40gdscript");
});

test("finds lowercased percent-encoded paths produced by path normalization", () => {
  const doc = new Doc({
    name: "Example",
    slug: "example",
    mtime: 123,
    entries: [{ name: "a+b", path: "ops/a%2bb", type: "Ops" }],
  });

  const entry = doc.findEntryByPathAndHash("ops/a+b");
  assert.equal(entry?.path, "ops/a%2bb");
});

test("percent-encodes literal percent signs in file URLs without altering dbPath or literal @ paths", () => {
  const previousOrigin = config.docs_origin;
  config.docs_origin = "https://documents.devdocs.io";
  try {
    const godot = makeGodotDoc();
    const gdscript = godot.findEntryByPathAndHash("classes/class_%40gdscript");
    assert.ok(gdscript);
    assert.equal(
      gdscript.fileUrl(),
      "https://documents.devdocs.io/godot~4.2/classes/class_%2540gdscript.html?1722157192",
    );
    assert.equal(gdscript.dbPath(), "classes/class_%40gdscript");

    const css = new Doc({
      name: "CSS",
      slug: "css",
      mtime: 999,
      entries: [{ name: "@media", path: "at-rules/@media", type: "At-rules" }],
    });
    const media = css.findEntryByPathAndHash("at-rules/@media");
    assert.ok(media);
    assert.equal(
      media.fileUrl(),
      "https://documents.devdocs.io/css/at-rules/@media.html?999",
    );
  } finally {
    config.docs_origin = previousOrigin;
  }
});
