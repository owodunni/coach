import { zValidator } from "@hono/zod-validator";
import { type Context, Hono } from "hono";
import { bodyLimit } from "hono/body-limit";
import { cors } from "hono/cors";
import { etag, RETAINED_304_HEADERS } from "hono/etag";
import { z } from "zod";
import type { Environment } from "../api.ts";
import { mayDelete, mayWrite } from "../keys.ts";
import { problem } from "../problem.ts";
import {
  type Collection,
  companies,
  type Draft,
  kinds,
  muscles,
  styles,
  zones,
} from "./logic.ts";

const texts = z.array(z.string());
const item = { name: z.string(), retired: z.boolean().default(false) };

const videoAndSources = {
  video: z.string().nullable().default(null),
  sources: z
    .array(z.strictObject({ title: z.string(), address: z.string() }))
    .default([]),
};

const group = z.strictObject(item);
/** What is in a prescription, and whether the ids exist, is for `src/Library/Check.elm`. */
const equipment = z.strictObject({ ...item, group: z.string() });
const exercise = z
  .strictObject({
    ...item,
    equipment: texts,
    summary: z.string(),
    steps: texts,
    skills: texts,
    scalings: texts,
    substitutes: texts,
    timesAsMuch: z.record(z.string(), z.number()).default({}),
    ...videoAndSources,
    zones: z
      .strictObject({
        main: z.array(z.enum(zones)),
        lesser: z.array(z.enum(zones)),
      })
      .nullable()
      .default(null),
    muscles: z
      .strictObject({
        main: z.array(z.enum(muscles)),
        lesser: z.array(z.enum(muscles)),
      })
      .nullable()
      .default(null),
  })
  .refine((given) => (given.zones === null) !== (given.muscles === null), {
    path: ["zones"],
    error:
      "Say its muscles, or its zones when you do not know those. Not both.",
  });
const block = z.strictObject({
  ...item,
  kind: z.enum(kinds),
  style: z.enum(styles).default("crossFit"),
  company: z.enum(companies),
  prescription: z.record(z.string(), z.unknown()),
  goal: z.string().min(1).nullable().default(null),
  pairings: texts,
  ...videoAndSources,
});
const workout = z.strictObject({ ...item, blocks: texts, ...videoAndSources });

/** Older apps have a page at `/workouts/new` and know these groups. Your own items are `own-1`. */
const address = z.object({
  id: z
    .string()
    .max(60)
    .regex(
      /^(?!new$|own-)([a-z0-9]+(-[a-z0-9]+)*|freeWeights|barsAndRings|oddObjects)$/,
      "An id is lower-case words with dashes. “new” and “own-…” are taken.",
    ),
});

/** What the app has: nothing yet when it does not say. */
const known = z.object({
  series: z.string().default(""),
  since: z.coerce.number().int().min(0).default(0),
});

function refuseInvalid(
  result: { success: true } | { success: false; error: z.core.$ZodError },
  c: Context,
): Response | undefined {
  if (result.success) {
    return undefined;
  }
  // Hono does not read a body that does not say it is JSON.
  if (
    c.req.method === "PUT" &&
    c.req.header("Content-Type")?.includes("json") !== true
  ) {
    return problem(
      c,
      415,
      "not-json",
      "Send “Content-Type: application/json”.",
    );
  }
  const detail = result.error.issues.map(({ path, message }) =>
    [...path, message].join(": "),
  );
  return problem(c, 422, "invalid", detail.join("\n"));
}

/** The same for each, so that whoever knows one knows them all. */
function itemRoutes<C extends Collection>(
  collection: C,
  draft: z.ZodType<Draft<C>>,
): Hono<Environment> {
  const routes = new Hono<Environment>();
  routes
    .get("/", async (c) =>
      c.json({ [collection]: await c.var.library.list(collection) }),
    )
    .get("/:id", async (c) =>
      c.json(await c.var.library.find(collection, c.req.param("id"))),
    )
    .put(
      "/:id",
      mayWrite,
      bodyLimit({
        maxSize: 64 * 1024,
        onError: (c) => problem(c, 413, "too-long", "The most is 64 KiB."),
      }),
      zValidator("param", address, refuseInvalid),
      zValidator("json", draft, refuseInvalid),
      async (c) => {
        const { item, isNew } = await c.var.library.save(
          collection,
          c.req.valid("param").id,
          c.req.valid("json"),
        );
        return c.json(item, isNew ? 201 : 200);
      },
    )
    .delete("/:id", mayWrite, mayDelete, async (c) => {
      await c.var.library.delete(collection, c.req.param("id"));
      return c.body(null, 204);
    });
  return routes;
}

/** Everyone can read the library. A key can add and change, and some can delete. */
export const libraryRoutes = new Hono<Environment>()
  .use(cors({ allowMethods: ["GET"] }))
  // For apps from before `/changes`.
  .get(
    "/library",
    etag({
      retainedHeaders: [...RETAINED_304_HEADERS, "Access-Control-Allow-Origin"],
    }),
    async (c) =>
      // Ask every time, but download only what is new.
      c.json(await c.var.library.all(), 200, {
        "Cache-Control": "public, no-cache",
      }),
  )
  .get("/changes", zValidator("query", known, refuseInvalid), async (c) => {
    const { series, since } = c.req.valid("query");
    return c.json(await c.var.library.changesSince(series, since), 200, {
      "Cache-Control": "no-store",
    });
  })
  .route("/groups", itemRoutes("groups", group))
  .route("/equipment", itemRoutes("equipment", equipment))
  .route("/exercises", itemRoutes("exercises", exercise))
  .route("/blocks", itemRoutes("blocks", block))
  .route("/workouts", itemRoutes("workouts", workout));
