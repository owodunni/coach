import {
  type AnySQLiteColumn,
  index,
  integer,
  sqliteTable,
  text,
  unique,
} from "drizzle-orm/sqlite-core";

/** In this order, because each is made of the one before. */
export const collections = ["exercises", "blocks", "workouts"] as const;
export type Collection = (typeof collections)[number];

const statuses = ["active", "retired"] as const;
export type Status = (typeof statuses)[number];

/**
 * What `server/migrations/` makes, for the types of the queries. The triggers that keep
 * what is published are only there, because Drizzle has no word for them.
 */
export const publications = sqliteTable(
  "publications",
  {
    position: integer("position").primaryKey({ autoIncrement: true }),
    id: text("id").notNull().unique(),
    publishedAt: text("published_at").notNull(),
    publishedBy: text("published_by").notNull(),
    description: text("description").notNull(),
    reverses: text("reverses")
      .unique()
      .references((): AnySQLiteColumn => publications.id),
    idempotencyKey: text("idempotency_key").notNull(),
    fingerprint: text("fingerprint").notNull(),
  },
  (table) => [
    unique().on(table.publishedBy, table.idempotencyKey),
    index("publications_by_day").on(table.publishedBy, table.publishedAt),
  ],
);

export const versions = sqliteTable(
  "versions",
  {
    position: integer("position").primaryKey({ autoIncrement: true }),
    publication: text("publication")
      .notNull()
      .references(() => publications.id),
    collection: text("collection", { enum: collections }).notNull(),
    id: text("id").notNull(),
    version: integer("version").notNull(),
    status: text("status", { enum: statuses }).notNull(),
    content: text("content", { mode: "json" }).$type<unknown>().notNull(),
  },
  (table) => [
    unique().on(table.collection, table.id, table.version),
    index("versions_by_publication").on(table.publication),
  ],
);

export const keys = sqliteTable("keys", {
  name: text("name").primaryKey(),
  hash: text("hash").notNull().unique(),
  createdAt: text("created_at").notNull(),
  revokedAt: text("revoked_at"),
});
