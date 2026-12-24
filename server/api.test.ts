import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readdirSync, readFileSync, rmSync } from "node:fs";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, before, beforeEach, test } from "node:test";
import { Miniflare } from "miniflare";
import type { Elm as ElmModules } from "../src/Library/Check.elm";
import { drizzle } from "drizzle-orm/d1";
import { getTableConfig } from "drizzle-orm/sqlite-core";
import { api } from "./api/api.ts";
import { type Check, checkWith } from "./logic/check.ts";
import { sha256 } from "./logic/hash.ts";
import { entriesPerDay } from "./logic/publishing.ts";
import type { Item, Library } from "./repositories/items.ts";
import type { Publication } from "./repositories/publications.ts";
import { keys, publications, versions } from "./repositories/schema.ts";
import { servicesWith } from "./services.ts";

const key = "coach_test";

let check: Check;
let db: Awaited<ReturnType<typeof server.getD1Database>>;

/** One for each test. Starting a server takes much longer than adding a database. */
const names = Array.from(
  { length: 50 },
  (_, index) => `LIBRARY_${String(index)}`,
);
const server = new Miniflare({
  workers: [
    {
      config: {
        name: "databases",
        compatibilityDate: "2026-12-01",
        manifest: {
          mainModule: "index.js",
          modules: {
            "index.js": { type: "esm", contents: "export default {}" },
          },
        },
        env: Object.fromEntries(
          names.map((name) => [name, { type: "d1" as const, name }]),
        ),
      },
    },
  ],
});

before(() => {
  check = checkWith(compileElm());
});

beforeEach(async () => {
  const name = names.pop();
  assert.ok(name !== undefined, "There are more tests than databases.");
  db = await server.getD1Database(name);
  for (const file of readdirSync("server/migrations").sort()) {
    await db.batch(
      statements(readFileSync(join("server/migrations", file), "utf8")).map(
        (sql) => db.prepare(sql),
      ),
    );
  }
  await addKey("claude", key);
});

after(async () => {
  await server.dispose();
});

function compileElm(): Pick<typeof ElmModules, "Library"> {
  const folder = mkdtempSync(join(tmpdir(), "coach-"));
  try {
    const file = join(folder, "check.js");
    execFileSync(
      "node_modules/.bin/elm",
      ["make", "src/Library/Check.elm", "--optimize", `--output=${file}`],
      { stdio: ["ignore", "ignore", "inherit"] },
    );
    const { Elm } = createRequire(file)(file) as {
      Elm: Pick<typeof ElmModules, "Library">;
    };
    return Elm;
  } finally {
    rmSync(folder, { recursive: true });
  }
}

/** A trigger has a semicolon of its own, before its END. */
function statements(sql: string): string[] {
  return sql
    .replaceAll(/^--.*$/gm, "")
    .split(/;\n(?!END)/)
    .filter((statement) => statement.trim() !== "");
}

async function addKey(name: string, secret: string): Promise<void> {
  await db
    .prepare("INSERT INTO keys (name, hash, created_at) VALUES (?, ?, '')")
    .bind(name, await sha256(secret))
    .run();
}

async function send(path: string, request: RequestInit): Promise<Response> {
  return api.request(path, request, servicesWith(drizzle(db), check));
}

async function get(
  path: string,
  headers: Record<string, string> = { Authorization: `Bearer ${key}` },
): Promise<Response> {
  return send(path, { headers });
}

async function post(
  path: string,
  body: unknown,
  headers: Record<string, string> = {},
): Promise<Response> {
  return send(path, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${key}`,
      "Content-Type": "application/json",
      "Idempotency-Key": crypto.randomUUID(),
      ...headers,
    },
    body: JSON.stringify(body),
  });
}

async function publish(...entries: unknown[]): Promise<Response> {
  return post("/v1/publications", { description: "A test", entries });
}

async function read<T>(response: Response): Promise<T> {
  return (await response.json()) as T;
}

async function library(): Promise<Library> {
  return read<Library>(await get("/v1/library", {}));
}

async function assertProblem(
  response: Response,
  status: number,
  type: string,
  detail = /./,
): Promise<void> {
  const problem = await read<{ type: string; detail: string }>(response);
  assert.equal(problem.type, `urn:coach:problem:${type}`, problem.detail);
  assert.equal(response.status, status);
  assert.match(problem.detail, detail);
}

function row(change: object = {}): object {
  return {
    collection: "exercises",
    id: "ring-row",
    replaces: null,
    status: "active",
    content: {
      id: "ring-row",
      name: "Ring rows",
      equipment: [],
      summary: "Pull yourself up to the rings.",
      steps: [],
      skills: [],
      scalings: [],
      substitutes: [],
    },
    ...change,
  };
}

function block(exercise: string, change: object = {}, rounds = 1): object {
  const round = [
    {
      target: { type: "reps", count: 10 },
      load: null,
      exercise,
      note: null,
    },
  ];
  return {
    collection: "blocks",
    id: "many-rows",
    replaces: null,
    status: "active",
    content: {
      id: "many-rows",
      name: "Many rows",
      kind: "metcon",
      company: "solo",
      prescription: {
        format: { type: "forTime", rounds: 1, capSeconds: 600 },
        rounds: Array.from({ length: rounds }, () => round),
      },
      pairings: [],
      ...change,
    },
  };
}

function workout(...blocks: string[]): object {
  return {
    collection: "workouts",
    id: "rows",
    replaces: null,
    status: "active",
    content: { id: "rows", name: "Rows", blocks },
  };
}

void test("starts with a library that the app can read", async () => {
  const found = await library();
  assert.deepEqual(await check(found), []);
  assert.ok(found.workouts.length > 20);
});

void test("sends the library again only when it changed", async () => {
  const etag = (await get("/v1/library")).headers.get("ETag") ?? "";
  const again = { "If-None-Match": `W/${etag}` };
  assert.equal((await get("/v1/library", again)).status, 304);
  await publish(row());
  assert.equal((await get("/v1/library", again)).status, 200);
});

void test("publishes an exercise, a block with it and a workout together", async () => {
  const response = await publish(
    row(),
    block("ring-row"),
    workout("hinge-practice", "many-rows"),
  );
  const publication = await read<Publication>(response);
  assert.equal(response.status, 201);
  assert.equal(
    response.headers.get("Location"),
    `/v1/publications/${publication.id}`,
  );
  assert.equal(publication.publishedBy, "claude");
  assert.deepEqual(
    await read(await get(`/v1/publications/${publication.id}`)),
    publication,
  );
  assert.equal((await library()).workouts.at(-1)?.id, "rows");
  const current = await read<Item>(await get("/v1/exercises/ring-row", {}));
  assert.equal(current.version, 1);
});

void test("publishes all of it or nothing", async () => {
  const before = await library();
  await assertProblem(
    await publish(row(), block("ring-roww")),
    422,
    "invalid-publication",
    /blocks\/many-rows: [^]*There is no exercise “ring-roww”/,
  );
  assert.deepEqual(await library(), before);
});

void test("refuses what the app could not read or run", async () => {
  for (const [entry, detail] of [
    [row({ id: "own-1" }), /own-/],
    [row({ id: "new" }), /new/],
    [row({ id: "Ring row" }), /lower-case/],
    [row({ id: "other" }), /another id/],
    [row({ status: "deleted" }), /retired/],
    [row({ replaces: undefined }), /replaces/],
    [block("air-squat", {}, 2), /more different rounds/],
    [block("air-squat", { pairings: ["gone"] }), /no block “gone”/],
    [workout("many-rows"), /There is no block “many-rows”/],
    [workout("cindy", "jacks-and-squats"), /only one warm-up/],
    [workout("cindy", "hinge-practice"), /ends with a main block/],
  ] as const) {
    await assertProblem(
      await publish(entry),
      422,
      "invalid-publication",
      detail,
    );
  }
  await assertProblem(
    await publish(row(), row()),
    422,
    "invalid-publication",
    /same thing/,
  );
});

void test("refuses a change to an exercise that would make it need itself", async () => {
  const current = await read<Item>(await get("/v1/exercises/hip-hinge"));
  await assertProblem(
    await publish({
      collection: "exercises",
      id: "hip-hinge",
      replaces: 1,
      status: "active",
      content: { ...(current.content as object), skills: ["hip-hinge"] },
    }),
    422,
    "invalid-publication",
    /exercises\/hip-hinge/,
  );
});

void test("refuses a change to a version that is not the newest", async () => {
  await publish(row());
  await assertProblem(await publish(row()), 409, "version-conflict", /1/);
  assert.equal((await publish(row({ replaces: 1 }))).status, 201);
  await assertProblem(
    await publish(row({ replaces: 1 })),
    409,
    "version-conflict",
    /version 2/,
  );
});

void test("lets only one of two changes at the same moment win", async () => {
  const statuses = (await Promise.all([publish(row()), publish(row())])).map(
    ({ status }) => status,
  );
  assert.deepEqual(statuses.sort(), [201, 409]);
});

void test("publishes once, however often the request is sent", async () => {
  const body = { description: "A test", entries: [row()] };
  const headers = { "Idempotency-Key": "the-same-key" };
  const responses = await Promise.all([
    post("/v1/publications", body, headers),
    post("/v1/publications", body, headers),
  ]);
  const later = await post("/v1/publications", body, headers);
  assert.equal(later.headers.get("Idempotency-Replayed"), "true");
  const ids = await Promise.all(
    [...responses, later].map(
      async (response) => (await read<Publication>(response)).id,
    ),
  );
  assert.equal(new Set(ids).size, 1);
  await assertProblem(
    await post("/v1/publications", { ...body, description: "B" }, headers),
    422,
    "idempotency-key-reused",
  );
  await assertProblem(
    await post("/v1/publications", body, { "Idempotency-Key": "" }),
    400,
    "idempotency-key-missing",
  );
});

void test("keeps a retired exercise for the blocks that use it", async () => {
  const response = await publish({
    collection: "exercises",
    id: "air-squat",
    replaces: 1,
    status: "retired",
  });
  assert.equal(response.status, 201);
  const found = await library();
  const airSquat = found.exercises.find(({ id }) => id === "air-squat");
  assert.equal(airSquat?.status, "retired");
  assert.deepEqual(await check(found), []);
});

void test("reverses a publication with another one", async () => {
  const before = await library();
  const airSquat = before.exercises.find(({ id }) => id === "air-squat");
  assert.ok(airSquat);
  const mistake = await read<Publication>(
    await publish(row(), {
      collection: "exercises",
      id: "air-squat",
      replaces: 1,
      status: "retired",
    }),
  );
  const address = `/v1/publications/${mistake.id}/reversals`;
  const reversal = await read<Publication>(await post(address, null));

  assert.equal(reversal.reverses, mistake.id);
  const after = await library();
  const restored = after.exercises.find(({ id }) => id === "air-squat");
  assert.ok(restored);
  assert.deepEqual(restored.content, airSquat.content);
  assert.deepEqual([restored.status, restored.version], ["active", 3]);
  assert.equal(
    after.exercises.find(({ id }) => id === "ring-row")?.status,
    "retired",
  );
  const found = await read<Publication>(
    await get(`/v1/publications/${mistake.id}`),
  );
  assert.equal(found.reversedBy, reversal.id);
  await assertProblem(await post(address, null), 409, "already-reversed");
});

void test("does not reverse what was changed since", async () => {
  const first = await read<Publication>(await publish(row()));
  await publish(row({ replaces: 1 }));
  await assertProblem(
    await post(`/v1/publications/${first.id}/reversals`, null),
    409,
    "version-conflict",
  );
});

void test("lists every version and publication, newest first", async () => {
  await publish(row());
  for (let version = 1; version <= 20; version++) {
    await publish(row({ replaces: version }));
  }
  const { versions } = await read<{ versions: Item[] }>(
    await get("/v1/exercises/ring-row/versions"),
  );
  assert.equal(versions.length, 21);
  assert.equal(versions[0]?.version, 21);

  interface Page {
    publications: Publication[];
    next: string | null;
  }
  const page = await read<Page>(await get("/v1/publications"));
  assert.equal(page.publications.length, 20);
  assert.ok(page.next !== null);
  const last = await read<Page>(await get(page.next));
  assert.deepEqual(
    last.publications.map(({ publishedBy }) => publishedBy),
    ["claude", "migration"],
  );
  assert.equal(last.next, null);
});

void test("needs a key that is not revoked for all but the library", async () => {
  for (const headers of [{}, { Authorization: "Bearer coach_wrong" }]) {
    for (const path of [
      "/v1/publications",
      "/v1/publications/pub_first",
      "/v1/workouts/cindy/versions",
    ]) {
      await assertProblem(await get(path, headers), 401, "unauthorized");
    }
  }
  for (const path of [
    "/v1/library",
    "/v1/workouts",
    "/v1/workouts/cindy",
    "/v1/blocks/cindy",
  ]) {
    assert.equal((await get(path, {})).status, 200);
  }
  await db.prepare("UPDATE keys SET revoked_at = 'now'").run();
  await assertProblem(await publish(row()), 401, "unauthorized");
});

void test("limits what a key can add in a day", async () => {
  await publish(row());
  await db.batch(
    Array.from({ length: entriesPerDay - 1 }, (_, index) =>
      db
        .prepare(
          `INSERT INTO versions (publication, collection, id, version, status, content)
           SELECT id, 'exercises', ?, 1, 'retired', '{}' FROM publications WHERE published_by = 'claude'`,
        )
        .bind(`filler-${String(index)}`),
    ),
  );
  const response = await publish(row({ replaces: 1 }));
  assert.ok(response.headers.has("Retry-After"));
  await assertProblem(response, 429, "daily-limit-reached");

  await addKey("owner", "coach_owner");
  const other = await post(
    "/v1/publications",
    { description: "A test", entries: [row({ replaces: 1 })] },
    { Authorization: "Bearer coach_owner" },
  );
  // Although the app cannot read the fillers: they were there before.
  assert.equal(other.status, 201);
});

void test("has no way to change or delete what is published", async () => {
  for (const method of ["PUT", "PATCH", "DELETE"]) {
    for (const path of [
      "/v1/library",
      "/v1/workouts",
      "/v1/workouts/cindy",
      "/v1/workouts/cindy/versions",
      "/v1/publications",
      "/v1/publications/pub_first",
      "/v1/publications/pub_first/reversals",
    ]) {
      const response = await send(path, {
        method,
        headers: { Authorization: `Bearer ${key}` },
      });
      await assertProblem(response, 405, "method-not-allowed");
    }
  }
});

void test("has a database that refuses it too", async () => {
  for (const sql of [
    "DELETE FROM versions",
    "DELETE FROM publications",
    "UPDATE versions SET content = '{}'",
    "UPDATE publications SET description = ''",
    `INSERT OR REPLACE INTO versions (publication, collection, id, version, status, content)
     VALUES ('pub_first', 'workouts', 'cindy', 1, 'active', '{}')`,
  ]) {
    await assert.rejects(db.prepare(sql).run(), /never|not the next/, sql);
  }
});

void test("answers what it does not know with a problem", async () => {
  for (const path of [
    "/v1",
    "/v1/nothing",
    "/v1/workouts/nothing",
    "/v1/blocks/nothing",
    "/v1/workouts/cindy/versions/1/more",
    "/v1/publications/nothing",
  ]) {
    await assertProblem(await get(path), 404, "not-found");
  }
  await assertProblem(
    await post("/v1/publications", "x".repeat(70_000)),
    413,
    "too-long",
  );
});

void test("says what is wrong with a body that is no publication", async () => {
  const bad = async (
    body: string,
    headers: Record<string, string>,
  ): Promise<Response> =>
    send("/v1/publications", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${key}`,
        "Idempotency-Key": crypto.randomUUID(),
        ...headers,
      },
      body,
    });
  const json = { "Content-Type": "application/json" };
  await assertProblem(await bad("{", json), 400, "not-json");
  await assertProblem(await bad("{}", {}), 415, "not-json", /Content-Type/);
  await assertProblem(
    await bad(JSON.stringify({ description: " ", entries: [] }), json),
    422,
    "invalid-publication",
    /description[^]*entries/,
  );
  await assertProblem(
    await publish({ ...row(), staus: "active" }),
    422,
    "invalid-publication",
    /staus/,
  );
});

void test("lets every website read the library, also when nothing changed", async () => {
  const response = await get("/v1/library", {});
  const again = await get("/v1/library", {
    "If-None-Match": response.headers.get("ETag") ?? "",
  });
  assert.equal(again.status, 304);
  for (const { headers } of [response, again]) {
    assert.equal(headers.get("Access-Control-Allow-Origin"), "*");
    assert.equal(headers.get("Cache-Control"), "public, no-cache");
  }
  const secret = await get("/v1/publications");
  assert.equal(secret.headers.get("Access-Control-Allow-Origin"), null);
  assert.equal(secret.headers.get("Cache-Control"), "no-store");
});

void test("describes the tables as the migrations make them", async () => {
  for (const { name: table, columns } of [
    getTableConfig(publications),
    getTableConfig(versions),
    getTableConfig(keys),
  ]) {
    const { results } = await db
      .prepare(`PRAGMA table_info(${table})`)
      .all<{ name: string; type: string; notnull: number; pk: number }>();
    assert.deepEqual(
      columns.map((column) => ({
        name: column.name,
        type: column.getSQLType().toUpperCase(),
        required: column.notNull,
      })),
      results.map(({ name, type, notnull, pk }) => ({
        name,
        type,
        required: notnull === 1 || pk === 1,
      })),
    );
  }
});
