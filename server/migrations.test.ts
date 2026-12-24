import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { cpSync, mkdtempSync, readdirSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";

const migrations = "server/migrations";

void test("has a migration for everything in the schema", () => {
  const folder = mkdtempSync(join(tmpdir(), "coach-migrations-"));
  try {
    cpSync(migrations, folder, { recursive: true });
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
      readdirSync(folder),
      readdirSync(migrations),
      "Run `pnpm run migration:new --name <what-it-adds>`.",
    );
  } finally {
    rmSync(folder, { recursive: true });
  }
});
