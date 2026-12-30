// @ts-check

import assert from "node:assert/strict";
import test from "node:test";

import { Doc } from "../../assets/javascripts/models/doc.js";

test("two Godot types with the same slug open different pages", () => {
  const doc = new Doc({
    name: "Godot",
    slug: "godot~4.2",
    types: [
      { name: "@GDScript", slug: "gdscript", count: 49 },
      { name: "GDScript", slug: "gdscript", count: 2 },
    ],
  });

  const [annotations, script] = doc.types.all();
  assert.equal(annotations.fullPath(), "/godot~4.2-gdscript/");
  assert.equal(script.fullPath(), "/godot~4.2-gdscript-2/");
  assert.equal(doc.types.findBy("slug", script.slug), script);
});

test("a numbered type keeps its URL even when it comes last", () => {
  const types = [
    { name: "A!", slug: "a" },
    { name: "A?", slug: "a" },
    { name: "A.", slug: "a" },
    { name: "A 2", slug: "a-2" },
  ];
  const doc = new Doc({ name: "Example", slug: "example", types });
  const slugs = () => doc.types.all().map((type) => type.slug);
  assert.deepEqual(slugs(), ["a", "a-3", "a-4", "a-2"]);
  doc.resetTypes(types);
  assert.deepEqual(slugs(), ["a", "a-3", "a-4", "a-2"]);
});
