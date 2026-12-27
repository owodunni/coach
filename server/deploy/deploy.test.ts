import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { afterEach, beforeEach, test } from "node:test";

const library = {
  equipment: [{ id: "rope", position: 1 }],
  exercises: [{ id: "rope-climb", position: 1 }],
  blocks: [{ id: "climbs", position: 1 }],
  workouts: [{ id: "climb", position: 1 }],
};
const page = {
  series: "a",
  since: 0,
  next: 4,
  more: false,
  changes: Object.entries(library).flatMap(([collection, items]) =>
    items.map((item) => ({ collection, id: item.id, item })),
  ),
};
const apply =
  "d1 migrations apply its-id --dir server/migrations --pattern server/migrations/*/migration.sql";
const previewDeploy = "previews deploy --preview-name fix-timer with its-id";

let folder: string;

beforeEach(() => {
  folder = mkdtempSync(join(tmpdir(), "coach-deploy-"));
});

afterEach(() => {
  rmSync(folder, { recursive: true });
});

/** With a `cf` that only writes down what it was asked, and the database it was given. */
function deploy(
  branch: string,
  databases: string[],
  production: object | null = page,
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
if [ "$2" = list ]; then
  if [ -e created ]; then echo '[{"name":"coach-library-previews","uuid":"its-id"}]'; else echo '${list}'; fi
else
  if [ "$2" = create ]; then touch created; fi
  echo "$*" "\${LIBRARY_DATABASE_ID:+with $LIBRARY_DATABASE_ID}"
fi
`,
    { mode: 0o755 },
  );
  writeFileSync(
    join(folder, "curl"),
    `#!/bin/sh
${production === null ? "exit 22" : `echo '${JSON.stringify(production)}'`}
`,
    { mode: 0o755 },
  );
  const { status, stdout, stderr } = spawnSync(
    process.execPath,
    [resolve("server/deploy/deploy.ts")],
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

void test("gives a branch the database of the previews, with what is on the real server", () => {
  const { asked } = deploy("fix/timer", [
    "coach-library",
    "coach-library-previews",
  ]);
  assert.equal(asked.length, 6);
  assert.equal(asked[0], apply);
  Object.entries(library).forEach(([collection, items], index) => {
    const query = asked[index + 1] ?? "";
    assert.ok(
      query.startsWith(`d1 query its-id --sql INSERT INTO ${collection} `),
    );
    assert.ok(query.endsWith(`--params ${JSON.stringify(items)} with its-id`));
  });
  assert.equal(asked[5], previewDeploy);
});

void test("deploys a preview also when it cannot copy the library", () => {
  const { asked, said } = deploy("fix/timer", ["coach-library-previews"], null);
  assert.deepEqual(asked, [apply, previewDeploy]);
  assert.match(said, /keeps the library it had/);
});

void test("makes a missing database only for the previews", () => {
  const main = deploy("main", ["coach-library-previews"]);
  assert.deepEqual(main.asked, []);
  assert.ok(!main.succeeded);
  assert.match(main.said, /d1 create --name coach-library`/);
  const preview = deploy("fix/timer", ["coach-library"], null);
  assert.deepEqual(preview.asked, [
    "d1 create --name coach-library-previews",
    apply,
    previewDeploy,
  ]);
});

void test("does nothing outside a build", () => {
  const { asked, succeeded } = deploy("", ["coach-library"]);
  assert.deepEqual(asked, []);
  assert.ok(!succeeded);
});
