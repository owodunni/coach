import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { cpSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { afterEach, beforeEach, test } from "node:test";

const apply =
  "d1 migrations apply its-id --dir server/migrations --pattern server/migrations/*/migration.sql";

let folder: string;

beforeEach(() => {
  folder = mkdtempSync(join(tmpdir(), "coach-deploy-"));
  cpSync("server/migrations", join(folder, "server/migrations"), {
    recursive: true,
  });
});

afterEach(() => {
  rmSync(folder, { recursive: true });
});

/** With a `cf` that only writes down what it was asked, and the database it was given. */
function deploy(
  branch: string,
  databases: string[],
): { asked: string[]; succeeded: boolean; said: string } {
  const list = JSON.stringify(
    databases.map((name) => ({
      name,
      uuid: name.endsWith("-old") ? "wrong-id" : "its-id",
    })),
  );
  writeFileSync(
    join(folder, "cf"),
    `#!/bin/sh
if [ "$2" = list ]; then echo '${list}'; else echo "$*" "\${LIBRARY_DATABASE_ID:+with $LIBRARY_DATABASE_ID}"; fi
`,
    { mode: 0o755 },
  );
  const { status, stdout, stderr } = spawnSync(
    process.execPath,
    [resolve(".cloudflare/deploy.ts")],
    {
      cwd: folder,
      encoding: "utf8",
      env: {
        PATH: `${folder}:${process.env["PATH"] ?? ""}`,
        WORKERS_CI_BRANCH: branch,
      },
    },
  );
  return {
    asked: stdout
      .split("\n")
      .map((line) => line.trim())
      .filter((line) => line !== ""),
    succeeded: status === 0,
    said: stderr,
  };
}

void test("applies the migrations before it deploys main", () => {
  const { asked, succeeded } = deploy("main", [
    "coach-library-old",
    "coach-library",
  ]);
  assert.ok(succeeded);
  assert.deepEqual(asked, [apply, "deploy with its-id"]);
});

void test("gives a branch the database of the previews", () => {
  const { asked } = deploy("fix/timer", [
    "coach-library",
    "coach-library-previews",
  ]);
  assert.deepEqual(asked, [
    apply,
    "previews deploy --preview-name fix-timer with its-id",
  ]);
});

void test("deploys only a preview without a database", () => {
  const preview = deploy("fix/timer", ["coach-library"]);
  assert.deepEqual(preview.asked, ["previews deploy --preview-name fix-timer"]);
  const main = deploy("main", ["coach-library-previews"]);
  assert.deepEqual(main.asked, []);
  assert.ok(!main.succeeded);
  assert.match(main.said, /d1 create --name coach-library`/);
});

void test("refuses a migration that does more than add", () => {
  const migration = join(folder, "server/migrations/99999999999999_tidy");
  mkdirSync(migration);
  writeFileSync(join(migration, "migration.sql"), "DROP TABLE versions;");
  const { asked, succeeded, said } = deploy("main", ["coach-library"]);
  assert.deepEqual(asked, []);
  assert.ok(!succeeded);
  assert.match(said, /99999999999999_tidy does more than add/);
});

void test("does nothing outside a build", () => {
  const { asked, succeeded } = deploy("", ["coach-library"]);
  assert.deepEqual(asked, []);
  assert.ok(!succeeded);
});
