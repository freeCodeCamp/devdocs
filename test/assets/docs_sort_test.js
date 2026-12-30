import { test } from "node:test";
import assert from "node:assert/strict";
import { Docs } from "../../assets/javascripts/collections/docs.js";

/**
 * @param {[name: string, version?: string][]} docs
 * @returns {string[]} The docs in the order the sidebar lists them in.
 */
function sorted(docs) {
  const collection = new Docs(
    docs.map(([name, version]) => ({
      name,
      version,
      slug: `${name}~${version}`,
    })),
  );
  collection.sort();
  return collection.all().map((doc) => `${doc.name} ${doc.version || ""}`.trim());
}

test("sorts versions by number, the newest first", () => {
  assert.deepEqual(
    sorted([
      ["PostgreSQL", "9.6"],
      ["PostgreSQL", "19"],
      ["PostgreSQL", "9.4"],
      ["PostgreSQL", "10"],
    ]),
    ["PostgreSQL 19", "PostgreSQL 10", "PostgreSQL 9.6", "PostgreSQL 9.4"],
  );
  assert.deepEqual(
    sorted([
      ["CMake", "3.9"],
      ["CMake", "3.31"],
      ["CMake", "4.4"],
      ["CMake", "3.10"],
    ]),
    ["CMake 4.4", "CMake 3.31", "CMake 3.10", "CMake 3.9"],
  );
});

test("puts the doc without a version, the latest one, first", () => {
  const expected = ["Node.js", "Node.js 24 LTS", "Node.js 8 LTS"];
  assert.deepEqual(
    sorted([["Node.js", "8 LTS"], ["Node.js"], ["Node.js", "24 LTS"]]),
    expected,
  );
  assert.deepEqual(
    sorted([["Node.js"], ["Node.js", "24 LTS"], ["Node.js", "8 LTS"]]),
    expected,
  );
});

test("sorts by name first, whatever its case", () => {
  assert.deepEqual(sorted([["npm"], ["Vue", "3"], ["Git"], ["Vue", "2"]]), [
    "Git",
    "npm",
    "Vue 3",
    "Vue 2",
  ]);
});
