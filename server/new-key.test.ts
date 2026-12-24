import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { afterEach, beforeEach, test } from "node:test";

let folder: string;

beforeEach(() => {
  folder = mkdtempSync(join(tmpdir(), "coach-new-key-"));
  writeFileSync(join(folder, "asked"), "");
});

afterEach(() => {
  rmSync(folder, { recursive: true });
});

/** With a `cf` that knows both databases, and ends a query with this exit code. */
function newKey(
  parameters: string[],
  queryExit = 0,
): { asked: string; printed: string; succeeded: boolean } {
  const list = JSON.stringify([
    { name: "coach-library-previews", uuid: "previews-id" },
    { name: "coach-library", uuid: "main-id" },
  ]);
  writeFileSync(
    join(folder, "cf"),
    `#!/bin/sh
if [ "$2" = list ]; then echo '${list}'; else echo "$*" > asked; echo result; exit ${String(queryExit)}; fi
`,
    { mode: 0o755 },
  );
  const { status, stdout } = spawnSync(
    process.execPath,
    [resolve("server/new-key.ts"), ...parameters],
    {
      cwd: folder,
      encoding: "utf8",
      env: { PATH: `${folder}:${process.env["PATH"] ?? ""}` },
    },
  );
  return {
    asked: readFileSync(join(folder, "asked"), "utf8"),
    printed: stdout,
    succeeded: status === 0,
  };
}

void test("prints only the key, and gives the database only its hash", () => {
  const { asked, printed, succeeded } = newKey(["claude-code"]);
  assert.ok(succeeded);
  assert.match(printed, /^coach_[\w-]{43}\n$/);
  const key = printed.trim();
  const hash = createHash("sha256").update(key).digest("hex");
  assert.ok(asked.startsWith("d1 query main-id --sql INSERT INTO api_keys "));
  assert.ok(asked.includes(`('claude-code', '${hash}', false, `));
  assert.ok(!asked.includes(key));
});

void test("makes a key that may delete, for the previews", () => {
  const { asked } = newKey(["owner", "--may-delete", "--previews"]);
  assert.ok(asked.startsWith("d1 query previews-id "));
  assert.match(asked, /\('owner', '[0-9a-f]{64}', true, /);
});

void test("prints no key that the server does not accept", () => {
  const { printed, succeeded } = newKey(["claude-code"], 1);
  assert.ok(!succeeded);
  assert.equal(printed, "");
});

void test("asks for nothing with a name that could change the query", () => {
  const { asked, succeeded } = newKey(["x'); DROP TABLE api_keys; --"]);
  assert.ok(!succeeded);
  assert.equal(asked, "");
});
