import {
  index,
  integer,
  primaryKey,
  sqliteTable,
  text,
  unique,
} from "drizzle-orm/sqlite-core";

/** `src/Wiki/Glossary.elm` says what the words in here mean. */
export const kinds = [
  "warmUp",
  "skill",
  "strength",
  "metcon",
  "flow",
  "coolDown",
] as const;
export const styles = [
  "crossFit",
  "hyrox",
  "tabata",
  "hiit",
  "flow",
  "calisthenics",
  "yoga",
] as const;
export const companies = ["solo", "withPartner"] as const;

export const zones = [
  "thighs",
  "hips",
  "lowerLegs",
  "push",
  "pull",
  "core",
] as const;
export const muscles = [
  "quads",
  "glutes",
  "hamstrings",
  "calves",
  "shins",
  "chest",
  "shoulders",
  "triceps",
  "upperBack",
  "traps",
  "biceps",
  "forearms",
  "abs",
  "obliques",
  "lowerBack",
] as const;

interface Working<Part> {
  main: Part[];
  lesser: Part[];
}

export const collections = [
  "groups",
  "equipment",
  "exercises",
  "blocks",
  "workouts",
] as const;

/** What every item has. */
const item = {
  /** The order they were added in, which the workout of the day follows. */
  position: integer("position").primaryKey(),
  id: text("id").notNull().unique(),
  name: text("name").notNull(),
  /** No longer offered, but still there for what uses it, also on someone's phone. */
  retired: integer("retired", { mode: "boolean" }).notNull().default(false),
  createdAt: text("created_at").notNull(),
  updatedAt: text("updated_at").notNull(),
};

export const groups = sqliteTable("groups", item);

export const equipment = sqliteTable("equipment", {
  ...item,
  /** The id of a group. */
  group: text("group").notNull(),
});

const videoAndSources = {
  /** The id of a video on YouTube. */
  video: text("video"),
  sources: text("sources", { mode: "json" })
    .$type<{ title: string; address: string }[]>()
    .notNull()
    .default([]),
};

export const exercises = sqliteTable("exercises", {
  ...item,
  /** Ids of equipment. */
  equipment: text("equipment", { mode: "json" }).$type<string[]>().notNull(),
  summary: text("summary").notNull(),
  steps: text("steps", { mode: "json" }).$type<string[]>().notNull(),
  /** Ids of exercises. */
  skills: text("skills", { mode: "json" }).$type<string[]>().notNull(),
  scalings: text("scalings", { mode: "json" }).$type<string[]>().notNull(),
  /** Ids of exercises. */
  substitutes: text("substitutes", { mode: "json" })
    .$type<string[]>()
    .notNull(),
  /** By the id of a substitute. */
  timesAsMuch: text("times_as_much", { mode: "json" })
    .$type<Record<string, number>>()
    .notNull()
    .default({}),
  ...videoAndSources,
  /** Empty when its muscles say so, and for one from before there were zones. A stretch has none, and says so. */
  zones: text("zones", { mode: "json" }).$type<
    Working<(typeof zones)[number]>
  >(),
  muscles: text("muscles", { mode: "json" }).$type<
    Working<(typeof muscles)[number]>
  >(),
});

export const blocks = sqliteTable("blocks", {
  ...item,
  kind: text("kind", { enum: kinds }).notNull(),
  style: text("style", { enum: styles }).notNull().default("crossFit"),
  company: text("company", { enum: companies }).notNull(),
  /** The format and the sets of each round, as `src/Workouts/Json.elm` writes them. */
  prescription: text("prescription", { mode: "json" })
    .$type<unknown>()
    .notNull(),
  goal: text("goal"),
  /** Ids of the blocks it goes well with. */
  pairings: text("pairings", { mode: "json" }).$type<string[]>().notNull(),
  ...videoAndSources,
});

export const workouts = sqliteTable("workouts", {
  ...item,
  /** Ids of blocks, in the order you do them. */
  blocks: text("blocks", { mode: "json" }).$type<string[]>().notNull(),
  ...videoAndSources,
});

export const tables = { groups, equipment, exercises, blocks, workouts };

/**
 * One row. The triggers raise the number with every change: `library/Library.tla` and
 * `src/Library/Sync.tla` say why.
 */
export const revision = sqliteTable("revision", {
  number: integer("number").notNull(),
  /** Another one when the numbers start over, as after restoring a backup. */
  series: text("series").notNull().default(""),
});

/**
 * The last change to each item, also to one that is gone. The triggers write it, so that a
 * migration cannot forget to.
 */
export const changes = sqliteTable(
  "changes",
  {
    number: integer("number").primaryKey(),
    collection: text("collection", { enum: collections }).notNull(),
    id: text("id").notNull(),
  },
  (table) => [unique().on(table.collection, table.id)],
);

/** Which items an item names. The triggers write it too. */
export const uses = sqliteTable(
  "uses",
  {
    collection: text("collection", { enum: collections }).notNull(),
    id: text("id").notNull(),
    usedCollection: text("used_collection", { enum: collections }).notNull(),
    usedId: text("used_id").notNull(),
    /** Not for a substitute or a pairing: the app can read the item without. */
    toBeRead: integer("to_be_read", { mode: "boolean" }).notNull(),
  },
  (table) => [
    primaryKey({
      columns: [table.collection, table.id, table.usedCollection, table.usedId],
    }),
    index("uses_by_used").on(table.usedCollection, table.usedId),
  ],
);

/** Every key can add and change. Only the hash, so that a copy of this opens nothing. */
export const apiKeys = sqliteTable("api_keys", {
  name: text("name").primaryKey(),
  hash: text("hash").notNull().unique(),
  mayDelete: integer("may_delete", { mode: "boolean" }).notNull(),
  createdAt: text("created_at").notNull(),
});
