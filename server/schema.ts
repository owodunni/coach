import { integer, sqliteTable, text } from "drizzle-orm/sqlite-core";

/** `src/Wiki/Glossary.elm` says what the words in here mean. */
export const kinds = [
  "warmUp",
  "skill",
  "strength",
  "metcon",
  "coolDown",
] as const;
export const companies = ["solo", "withPartner"] as const;

export const equipmentGroups = [
  "freeWeights",
  "barsAndRings",
  "machines",
  "oddObjects",
] as const;

export const zones = [
  "thighs",
  "hips",
  "lowerLegs",
  "push",
  "pull",
  "core",
] as const;
type Zone = (typeof zones)[number];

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

export const equipment = sqliteTable("equipment", {
  ...item,
  group: text("group", { enum: equipmentGroups }).notNull(),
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
  /** Empty for one from before there were zones. A stretch has none, and says so. */
  zones: text("zones", { mode: "json" }).$type<{
    main: Zone[];
    lesser: Zone[];
  }>(),
});

export const blocks = sqliteTable("blocks", {
  ...item,
  kind: text("kind", { enum: kinds }).notNull(),
  company: text("company", { enum: companies }).notNull(),
  /** The format and the sets of each round, as `src/Workouts/Json.elm` writes them. */
  prescription: text("prescription", { mode: "json" })
    .$type<unknown>()
    .notNull(),
  /** In words, such as "5–7 rounds". */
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

/** One row, which every write raises: `library/Library.tla` says why. */
export const revision = sqliteTable("revision", {
  number: integer("number").notNull(),
});

/** Every key can add and change. Only the hash, so that a copy of this opens nothing. */
export const apiKeys = sqliteTable("api_keys", {
  name: text("name").primaryKey(),
  hash: text("hash").notNull().unique(),
  mayDelete: integer("may_delete", { mode: "boolean" }).notNull(),
  createdAt: text("created_at").notNull(),
});
