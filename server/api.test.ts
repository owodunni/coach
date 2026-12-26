import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { createHash } from "node:crypto";
import { createRequire } from "node:module";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, before, beforeEach, test } from "node:test";
import { Miniflare } from "miniflare";
import type { Elm as ElmModules } from "../src/Library/Check.elm";
import { drizzle } from "drizzle-orm/d1";
import { migrate } from "drizzle-orm/d1/migrator";
import { api } from "./api.ts";
import { type Check, checkWith } from "./library/logic.ts";
import type { Item, Library } from "./library/repository.ts";

const writer = "coach_writer";
const deleter = "coach_deleter";

let check: Check;
let db: Awaited<ReturnType<typeof server.getD1Database>>;

/** One for each test. Starting a server takes much longer than adding a database. */
const names = Array.from(
  { length: 20 },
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
  await migrate(drizzle(db), { migrationsFolder: "server/migrations" });
  await addKey(writer, false);
  await addKey(deleter, true);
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

async function addKey(key: string, mayDelete: boolean): Promise<void> {
  const hash = createHash("sha256").update(key).digest("hex");
  await db
    .prepare("INSERT INTO api_keys VALUES (?, ?, ?, '')")
    .bind(key, hash, Number(mayDelete))
    .run();
}

async function send(
  method: string,
  path: string,
  {
    key,
    body,
    headers = {},
    checkedBy = check,
  }: {
    key?: string;
    body?: string;
    headers?: Record<string, string>;
    checkedBy?: Check;
  } = {},
): Promise<Response> {
  return api.request(
    `/v1/${path}`,
    {
      method,
      headers: {
        ...(key !== undefined && { Authorization: `Bearer ${key}` }),
        ...headers,
      },
      ...(body !== undefined && { body }),
    },
    { db: drizzle(db), check: checkedBy },
  );
}

async function put(
  path: string,
  content: object,
  checkedBy = check,
): Promise<Response> {
  return send("PUT", path, {
    key: writer,
    body: JSON.stringify(content),
    headers: { "Content-Type": "application/json" },
    checkedBy,
  });
}

async function remove(path: string, checkedBy = check): Promise<Response> {
  return send("DELETE", path, { key: deleter, checkedBy });
}

async function read<T>(response: Response): Promise<T> {
  return (await response.json()) as T;
}

async function library(): Promise<Library> {
  return read<Library>(await send("GET", "library"));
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

const row = {
  name: "Ring rows",
  equipment: [],
  summary: "Pull yourself up to the rings.",
  steps: [],
  skills: [],
  scalings: [],
  substitutes: [],
  zones: { main: ["pull"], lesser: [] },
};

function block(exercise: string, change: object = {}, rounds = 1): object {
  const round = [
    { target: { type: "reps", count: 10 }, load: null, exercise, note: null },
  ];
  return {
    name: "Many rows",
    kind: "metcon",
    company: "solo",
    prescription: {
      format: { type: "forTime", rounds: 1, capSeconds: 600 },
      rounds: Array.from({ length: rounds }, () => round),
    },
    pairings: [],
    ...change,
  };
}

function workout(...blocks: string[]): object {
  return { name: "Rows", blocks };
}

void test("starts with a library that the app can read", async () => {
  const found = await library();
  assert.deepEqual(await check(found), []);
  assert.deepEqual(
    [
      found.equipment.length,
      found.exercises.length,
      found.blocks.length,
      found.workouts.length,
    ],
    [25, 24, 32, 23],
  );
});

void test("lists and finds exercises, blocks and workouts by themselves", async () => {
  const all = await library();
  for (const collection of [
    "equipment",
    "exercises",
    "blocks",
    "workouts",
  ] as const) {
    assert.deepEqual(await read(await send("GET", collection)), {
      [collection]: all[collection],
    });
    const [first] = all[collection];
    assert.deepEqual(
      await read(await send("GET", `${collection}/${first?.id ?? ""}`)),
      first,
    );
  }
});

void test("keeps how much of a substitute to do", async () => {
  const twiceAsMany = {
    ...row,
    substitutes: ["single-under"],
    timesAsMuch: { "single-under": 2 },
  };
  assert.equal((await put("exercises/hops", twiceAsMany)).status, 201);
  const saved = await read<typeof twiceAsMany>(
    await send("GET", "exercises/hops"),
  );
  assert.deepEqual(saved.timesAsMuch, { "single-under": 2 });
});

void test("refuses an address in place of the id of a video", async () => {
  await assertProblem(
    await put("exercises/hops", {
      ...row,
      video: "https://youtu.be/82jNjDS19lg",
    }),
    422,
    "unreadable",
    /the 11 characters/,
  );
});

void test("keeps the video and the sources of an exercise, a block and a workout, and refuses a source that is no page", async () => {
  const videoAndSources = {
    video: "82jNjDS19lg",
    sources: [{ title: "Why", address: "https://example.com/why?a=b" }],
  };
  await put("exercises/hops", row);
  for (const path of ["exercises/hops", "blocks/cindy", "workouts/cindy"]) {
    const draft = await read<Record<string, unknown>>(await send("GET", path));
    for (const field of ["position", "id", "createdAt", "updatedAt"]) {
      Reflect.deleteProperty(draft, field);
    }
    assert.deepEqual([draft["video"], draft["sources"]], [null, []]);
    assert.equal(
      (await put(path, { ...draft, ...videoAndSources })).status,
      200,
    );
    const saved = await read<typeof videoAndSources>(await send("GET", path));
    assert.deepEqual(
      { video: saved.video, sources: saved.sources },
      videoAndSources,
    );
    await assertProblem(
      await put(path, {
        ...draft,
        sources: [{ title: "Why", address: "javascript:alert(1)" }],
      }),
      422,
      "unreadable",
      /from “https:\/\/” on/,
    );
  }
});

void test("lets two exercises take the place of each other, but not one that is missing", async () => {
  const instead = (id: string): object => ({ ...row, substitutes: [id] });
  await assertProblem(
    await put("exercises/hops", instead("skips")),
    422,
    "unreadable",
    /no other exercise “skips”/,
  );
  await put("exercises/hops", row);
  await put("exercises/skips", instead("hops"));
  assert.equal((await put("exercises/hops", instead("skips"))).status, 200);
  await assertProblem(
    await remove("exercises/skips"),
    409,
    "in-use",
    /exercises\/hops/,
  );
});

void test("sends the library again only when it changed", async () => {
  const response = await send("GET", "library");
  const headers = { "If-None-Match": response.headers.get("ETag") ?? "" };
  const again = await send("GET", "library", { headers });
  assert.equal(again.status, 304);
  for (const { headers } of [response, again]) {
    assert.equal(headers.get("Access-Control-Allow-Origin"), "*");
    assert.equal(headers.get("Cache-Control"), "public, no-cache");
  }
  await put("exercises/ring-row", row);
  assert.equal((await send("GET", "library", { headers })).status, 200);
});

void test("adds an exercise, a block with it and a workout with that", async () => {
  for (const [path, content] of [
    ["exercises/ring-row", row],
    ["blocks/many-rows", block("ring-row")],
    ["workouts/rows", workout("hinge-practice", "many-rows")],
  ] as const) {
    const response = await put(path, content);
    assert.equal(response.status, 201);
    assert.deepEqual(
      await read(await send("GET", path)),
      await read<Item>(response),
    );
  }
  assert.equal((await library()).workouts.at(-1)?.id, "rows");
});

void test("adds equipment, which stays while an exercise needs it", async () => {
  const yoke = { name: "Yoke", group: "oddObjects" };
  const carry = { ...row, name: "Yoke carry", equipment: ["yoke"] };
  await assertProblem(
    await put("exercises/yoke-carry", carry),
    422,
    "unreadable",
    /no equipment “yoke”/,
  );
  assert.equal((await put("equipment/yoke", yoke)).status, 201);
  assert.equal((await put("exercises/yoke-carry", carry)).status, 201);
  await assertProblem(
    await remove("equipment/yoke"),
    409,
    "in-use",
    /exercises\/yoke-carry/,
  );
  assert.equal(
    (await put("equipment/yoke", { ...yoke, retired: true })).status,
    200,
  );
  assert.deepEqual(await check(await library()), []);
});

void test("replaces an item, and leaves it in its place", async () => {
  const before = await library();
  const response = await put("exercises/push-up", {
    ...row,
    name: "Press-ups",
  });
  assert.equal(response.status, 200);
  const after = await library();
  assert.deepEqual(
    after.exercises.map(({ id }) => id),
    before.exercises.map(({ id }) => id),
  );
  const [old, changed] = [before, after].map(({ exercises }) =>
    exercises.find(({ id }) => id === "push-up"),
  );
  assert.equal(changed?.name, "Press-ups");
  assert.equal(changed.createdAt, old?.createdAt);
  assert.notEqual(changed.updatedAt, old?.updatedAt);
});

void test("refuses what the app could not read or run", async () => {
  const before = await library();
  for (const [path, content, type, detail] of [
    ["equipment/yoke", { name: "Yoke", group: "odd" }, "invalid", /group/],
    [
      "equipment/yoke",
      { name: "Y", group: "oddObjects" },
      "unreadable",
      /two letters/,
    ],
    ["exercises/own-1", row, "invalid", /own-/],
    ["exercises/new", row, "invalid", /new/],
    ["exercises/Ring-row", row, "invalid", /lower-case/],
    ["exercises/ring-row", { ...row, setps: [] }, "invalid", /setps/],
    ["exercises/ring-row", { ...row, name: 1 }, "invalid", /name/],
    ["exercises/ring-row", { ...row, zones: undefined }, "invalid", /zones/],
    ["exercises/ring-row", { ...row, skills: ["ring-row"] }, "unreadable", /./],
    ["blocks/rows", block("air-squat", { kind: "wod" }), "invalid", /kind/],
    ["blocks/rows", block("ring-roww"), "unreadable", /“ring-roww”/],
    ["blocks/rows", block("run", {}, 2), "unreadable", /different rounds/],
    ["blocks/rows", block("run", { pairings: ["no"] }), "unreadable", /“no”/],
    [
      "blocks/rows",
      block("run", {
        prescription: {
          format: { type: "forTime", rounds: 1, capSeconds: 600 },
          rounds: [
            [
              {
                target: { type: "reps", count: 5 },
                smallerTarget: { type: "reps", count: 10 },
                load: null,
                exercise: "run",
                note: null,
              },
            ],
          ],
        },
      }),
      "unreadable",
      /smaller/,
    ],
    ["workouts/rows", workout("gone"), "unreadable", /no block “gone”/],
    [
      "workouts/rows",
      workout("cindy", "jacks-and-squats"),
      "unreadable",
      /warm-ups come first/,
    ],
    [
      "workouts/rows",
      workout("cindy", "hinge-practice"),
      "unreadable",
      /ends with a main block/,
    ],
  ] as const) {
    await assertProblem(await put(path, content), 422, type, detail);
  }
  assert.deepEqual(await library(), before);
});

void test("refuses a change that breaks what uses it", async () => {
  await assertProblem(
    await put("blocks/hinge-practice", block("run", { kind: "coolDown" })),
    422,
    "unreadable",
    /workouts\//,
  );
});

void test("can be repaired when something in it is broken", async () => {
  await db.prepare("UPDATE blocks SET kind = 'odd' WHERE id = 'cindy'").run();
  assert.equal((await put("exercises/ring-row", row)).status, 201);
  assert.equal((await remove("exercises/ring-row")).status, 204);
});

void test("deletes only what nothing uses", async () => {
  await put("exercises/ring-row", row);
  await put("blocks/many-rows", block("ring-row"));
  await assertProblem(
    await remove("exercises/ring-row"),
    409,
    "in-use",
    /blocks\/many-rows/,
  );
  assert.equal((await remove("blocks/many-rows")).status, 204);
  assert.equal((await remove("exercises/ring-row")).status, 204);
  await assertProblem(await remove("exercises/ring-row"), 404, "not-found");
});

void test("keeps a retired exercise for the blocks that use it", async () => {
  await put("exercises/air-squat", { ...row, retired: true });
  const found = await library();
  assert.equal(
    found.exercises.find(({ id }) => id === "air-squat")?.retired,
    true,
  );
  assert.deepEqual(await check(found), []);
});

// The order that broke `library/Library.tla` before it compared the revision.
void test("refuses to delete an exercise that a block began to use meanwhile", async () => {
  await put("exercises/ring-row", row);
  const response = await remove("exercises/ring-row", async (found) => {
    const problems = await check(found);
    assert.equal(
      (await put("blocks/many-rows", block("ring-row"))).status,
      201,
    );
    return problems;
  });
  await assertProblem(response, 409, "outdated");
  assert.deepEqual(await check(await library()), []);
});

void test("needs a key to change something, and another kind to delete", async () => {
  for (const key of [undefined, "coach_wrong"]) {
    for (const method of ["PUT", "DELETE"]) {
      await assertProblem(
        await send(method, "workouts/cindy", key === undefined ? {} : { key }),
        401,
        "unauthorized",
      );
    }
  }
  const unused = "exercises/ring-row";
  assert.equal((await put(unused, row)).status, 201);
  await assertProblem(
    await send("DELETE", unused, { key: writer }),
    403,
    "forbidden",
  );
  assert.equal((await send("GET", unused)).status, 200);
  await db.prepare("DELETE FROM api_keys").run();
  await assertProblem(await put(unused, row), 401, "unauthorized");
});

void test("answers what it cannot use with a problem", async () => {
  for (const path of ["", "nothing", "workouts/nothing", "workouts/cindy/x"]) {
    await assertProblem(await send("GET", path), 404, "not-found");
  }
  const json = { "Content-Type": "application/json" };
  for (const [body, headers, status, type] of [
    ["{", json, 400, "not-json"],
    ["{}", {}, 415, "not-json"],
    ["x".repeat(70_000), json, 413, "too-long"],
  ] as const) {
    await assertProblem(
      await send("PUT", "workouts/rows", { key: writer, body, headers }),
      status,
      type,
    );
  }
});
