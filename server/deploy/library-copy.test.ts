import assert from "node:assert/strict";
import { globSync, readFileSync } from "node:fs";
import { DatabaseSync } from "node:sqlite";
import { test } from "node:test";
import { copyInto, inParts } from "./library-copy.ts";

void test("sends a large library in parts that fit in a command", () => {
  const items = Array.from({ length: 50 }, (_, id) => ({
    id,
    summary: "é".repeat(5000),
  }));
  const parts = inParts(items);
  assert.deepEqual(parts.flat(), items);
  assert.ok(parts.length > 1);
  for (const part of parts) {
    assert.ok(Buffer.byteLength(JSON.stringify(part)) < 128 * 1024);
  }
});

void test("adds new items in order, replaces old ones and keeps the rest", () => {
  const db = new DatabaseSync(":memory:");
  for (const file of globSync("server/migrations/*/migration.sql").sort()) {
    db.exec(readFileSync(file, "utf8"));
  }
  db.exec("ALTER TABLE workouts ADD COLUMN only_here TEXT DEFAULT 'kept'");
  const read = db.prepare(
    "SELECT id, name, retired, blocks, created_at, updated_at, only_here FROM workouts ORDER BY position",
  );
  const [first, ...others] = read.all();
  assert.ok(first !== undefined);

  const times = { createdAt: "2026-12-25", updatedAt: "2026-12-26" };
  const items = [
    { id: "z", name: "Athlete's", retired: true, blocks: ["a"], ...times },
    { id: first["id"], name: "New", retired: false, blocks: [], ...times },
    { id: "b", name: "Later", retired: false, blocks: [], ...times },
  ];
  const copy = db.prepare(copyInto("workouts", items));
  copy.run(JSON.stringify(items));
  assert.equal(copy.run(JSON.stringify(items)).changes, 0);

  const saved = { created_at: "2026-12-25", updated_at: "2026-12-26" };
  const row = { ...saved, retired: 0, blocks: "[]", only_here: "kept" };
  assert.deepEqual(
    read.all().map((found) => ({ ...found })),
    [
      { ...row, id: first["id"], name: "New" },
      ...others.map((other) => ({ ...other })),
      { ...row, id: "z", name: "Athlete's", retired: 1, blocks: '["a"]' },
      { ...row, id: "b", name: "Later" },
    ],
  );
});
