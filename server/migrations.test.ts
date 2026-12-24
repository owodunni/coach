import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { cpSync, mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { changes, migrationsFolder, readMigrations } from "./migrations.ts";

void test("only adds to what is published", () => {
  for (const { name, sql } of readMigrations(migrationsFolder)) {
    assert.deepEqual(changes(sql), [], name);
  }
});

void test("notices a migration that does more than add", () => {
  for (const sql of [
    "DROP TABLE `versions`;",
    "DROP TRIGGER versions_are_never_deleted;",
    "DELETE FROM versions;",
    "UPDATE versions SET status = 'retired';",
    "INSERT OR REPLACE INTO versions VALUES (1);",
    "REPLACE INTO versions VALUES (1);",
    "ALTER TABLE `__new_versions` RENAME TO `versions`;",
    "ALTER TABLE `versions` DROP COLUMN `content`;",
    "PRAGMA foreign_keys=OFF;",
    "WITH old AS (SELECT 1) DELETE FROM versions;",
    "/* tidy */ DELETE FROM versions;",
  ]) {
    assert.equal(changes(sql).length, 1, sql);
    assert.equal(changes(`CREATE INDEX a ON b (c); ${sql}`).length, 1, sql);
    assert.equal(
      changes(`CREATE INDEX a ON b (c);--> statement-breakpoint\n${sql}`)
        .length,
      1,
      sql,
    );
  }
});

void test("allows a migration that adds", () => {
  for (const sql of [
    "CREATE UNIQUE INDEX a ON b (c);",
    "ALTER TABLE `versions` ADD `note` text;",
    "INSERT INTO versions VALUES ('rest; DELETE -- it''s a text');",
    "CREATE TRIGGER a BEFORE DELETE ON b\nBEGIN SELECT RAISE(ABORT, 'no'); END;",
  ]) {
    assert.deepEqual(changes(sql), [], sql);
  }
});

void test("has a migration for everything in the schema", () => {
  const folder = mkdtempSync(join(tmpdir(), "coach-migrations-"));
  try {
    cpSync(migrationsFolder, folder, { recursive: true });
    execFileSync(
      "node_modules/.bin/drizzle-kit",
      [
        "generate",
        "--dialect=sqlite",
        "--schema=server/schema.ts",
        `--out=${folder}`,
        "--name=missing",
      ],
      { stdio: ["ignore", "ignore", "inherit"] },
    );
    assert.deepEqual(
      readMigrations(folder),
      readMigrations(migrationsFolder),
      "Run `pnpm run migration:new --name <what-it-adds>`.",
    );
  } finally {
    rmSync(folder, { recursive: true });
  }
});
