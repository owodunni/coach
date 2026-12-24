import { z } from "zod";
import { collections } from "../logic/publishing.ts";

const collection = z.enum(
  collections,
  "“collection” is “exercises”, “blocks” or “workouts”.",
);

export const itemsAddress = z.object({ collection });
export const itemAddress = z.object({ collection, id: z.string() });

export const pageQuery = z.object({ before: z.string().optional() });

export const idempotencyHeader = z.object({
  "idempotency-key": z.string().regex(/^[\w-]{8,100}$/),
});

const idRule =
  "“id” is up to 60 lower-case letters, digits and single dashes. “new” and “own-…” are taken.";

const entry = {
  collection,
  /** The app has a page at `/workouts/new`, and names what its user makes `own-1`. */
  id: z
    .string(idRule)
    .max(60, idRule)
    .regex(/^(?!new$|own-)[a-z0-9]+(-[a-z0-9]+)*$/, idRule),
  replaces: z
    .int("“replaces” is the version that you changed, or null when it is new.")
    .nullable(),
};

/** What the content says is for `src/Library/Check.elm`. */
export const newPublication = z.strictObject({
  description: z
    .string("“description” says why, in 1 to 200 characters.")
    .trim()
    .min(1, "“description” says why, in 1 to 200 characters.")
    .max(200, "“description” says why, in 1 to 200 characters."),
  entries: z
    .array(
      z.discriminatedUnion(
        "status",
        [
          z.strictObject({
            ...entry,
            status: z.literal("active"),
            content: z.record(
              z.string(),
              z.unknown(),
              "“content” is the whole item.",
            ),
          }),
          z.strictObject({ ...entry, status: z.literal("retired") }),
        ],
        "“status” is “active”, with a “content”, or “retired”, without one.",
      ),
      "“entries” is a list of 1 to 50 entries.",
    )
    .min(1, "“entries” is a list of 1 to 50 entries.")
    .max(50, "“entries” is a list of 1 to 50 entries.")
    .refine(
      (entries) =>
        new Set(entries.map((item) => `${item.collection}/${item.id}`)).size ===
        entries.length,
      "Two entries are about the same thing.",
    ),
});
