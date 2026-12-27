import { and, asc, eq, gt, max, type SQL, sql } from "drizzle-orm";
import type { BatchItem } from "drizzle-orm/batch";
import type { DrizzleD1Database } from "drizzle-orm/d1";
import type { RunnableQuery } from "drizzle-orm/runnable-query";
import {
  blocks,
  changes,
  collections,
  equipment,
  exercises,
  revision,
  uses,
  workouts,
} from "../schema.ts";

const tables = { equipment, exercises, blocks, workouts };

export interface Library {
  readonly equipment: readonly (typeof equipment.$inferSelect)[];
  readonly exercises: readonly (typeof exercises.$inferSelect)[];
  readonly blocks: readonly (typeof blocks.$inferSelect)[];
  readonly workouts: readonly (typeof workouts.$inferSelect)[];
}
export type Collection = keyof Library;
export type Item<C extends Collection = Collection> = Library[C][number];

type Rows = readonly [
  Library["equipment"],
  Library["exercises"],
  Library["blocks"],
  Library["workouts"],
];
type Query<Row> = RunnableQuery<readonly Row[], "sqlite">;
type ItemQueries = [
  Query<Item<"equipment">>,
  Query<Item<"exercises">>,
  Query<Item<"blocks">>,
  Query<Item<"workouts">>,
];

/** An item without what the database and its address say. */
export type Draft<C extends Collection = Collection> = Omit<
  Item<C>,
  "position" | "id" | "createdAt" | "updatedAt"
>;

/** What an item can name. */
const namedBy: Record<Collection, readonly Collection[]> = {
  equipment: [],
  exercises: ["equipment", "exercises"],
  blocks: ["exercises", "blocks"],
  workouts: ["blocks"],
};

/** `src/Library/Sync.tla` says how the app keeps up with these. */
export interface Changes {
  /** The numbers of another series say nothing here. */
  readonly series: string;
  /** Zero when this starts from nothing, whatever was asked. */
  readonly since: number;
  readonly next: number;
  readonly more: boolean;
  /** Each item once, as it is now: null when it is deleted. */
  readonly changes: readonly {
    readonly collection: Collection;
    readonly id: string;
    readonly item: Item | null;
  }[];
}

export class LibraryRepository {
  readonly #db: DrizzleD1Database;

  constructor(db: DrizzleD1Database) {
    this.#db = db;
  }

  /** In one batch, so that it is the library of one moment. */
  async all(): Promise<Library> {
    return libraryOf(await this.#db.batch(this.#items(() => undefined)));
  }

  async list(collection: Collection): Promise<readonly Item[]> {
    const table = tables[collection];
    return this.#db.select().from(table).orderBy(asc(table.position));
  }

  async find(collection: Collection, id: string): Promise<Item | undefined> {
    const table = tables[collection];
    const [found] = await this.#db.select().from(table).where(eq(table.id, id));
    return found;
  }

  /** At most so many of them, the oldest first. */
  async changesSince(
    series: string,
    number: number,
    most: number,
  ): Promise<Changes> {
    const since = sql<number>`(SELECT CASE WHEN ${revision.series} = ${series} AND ${revision.number} >= ${number} THEN ${number} ELSE 0 END FROM ${revision})`;
    const page = this.#db
      .select()
      .from(changes)
      .where(gt(changes.number, since))
      .orderBy(asc(changes.number))
      .limit(most);
    const [states, changed, ...items] = await this.#db.batch([
      this.#db
        .select({
          series: revision.series,
          since,
          newest: sql<number>`(${this.#db.select({ newest: max(changes.number) }).from(changes)})`,
        })
        .from(revision),
      page,
      ...this.#items(
        (collection) =>
          sql`(SELECT id FROM (${page}) WHERE collection = ${collection})`,
      ),
    ]);
    const state = onlyRow(states);
    const next = changed.at(-1)?.number ?? state.since;
    const library = libraryOf(items);
    const found = new Map(
      collections.map((collection) => [
        collection,
        new Map(
          library[collection].map((item): [string, Item] => [item.id, item]),
        ),
      ]),
    );
    return {
      series: state.series,
      since: state.since,
      next,
      more: next < state.newest,
      changes: changed.map(({ collection, id }) => ({
        collection,
        id,
        item: found.get(collection)?.get(id) ?? null,
      })),
    };
  }

  /**
   * As much of the library as the app needs to read the item, also as it would become, and
   * what the item could break: a workout depends on the kind of its blocks.
   */
  async around(
    collection: Collection,
    id: string,
    draft: Draft,
  ): Promise<{ revision: number; library: Library }> {
    // Any text could name something, so that this need not know the fields.
    const named = namedBy[collection].map(
      (other) =>
        sql`UNION SELECT ${other}, atom FROM json_tree(${JSON.stringify(draft)}) WHERE type = 'text'`,
    );
    const users =
      collection === "blocks"
        ? sql`UNION SELECT ${uses.collection}, ${uses.id} FROM ${uses} WHERE ${and(eq(uses.usedCollection, collection), eq(uses.usedId, id), eq(uses.collection, "workouts"))}`
        : sql``;
    const [states, ...items] = await this.#db.batch([
      this.#db.select().from(revision),
      ...this.#items(
        (other) => sql`(
          WITH RECURSIVE start (collection, id) AS (
            SELECT ${collection}, ${id} ${sql.join(named, sql` `)} ${users}
          ), needed (collection, id) AS (
            SELECT collection, id FROM start
            UNION
            SELECT ${uses.usedCollection}, ${uses.usedId} FROM needed
            JOIN ${uses} ON ${uses.collection} = needed.collection AND ${uses.id} = needed.id
            WHERE ${uses.toBeRead}
          )
          SELECT id FROM needed WHERE collection = ${other}
        )`,
      ),
    ]);
    return { revision: onlyRow(states).number, library: libraryOf(items) };
  }

  /** What names the item. */
  async usersOf(
    collection: Collection,
    id: string,
  ): Promise<{
    revision: number;
    users: readonly { collection: Collection; id: string }[];
  }> {
    const [states, users] = await this.#db.batch([
      this.#db.select().from(revision),
      this.#db
        .select({ collection: uses.collection, id: uses.id })
        .from(uses)
        .where(
          and(
            eq(uses.usedCollection, collection),
            eq(uses.usedId, id),
            sql`(${uses.collection}, ${uses.id}) <> (${collection}, ${id})`,
          ),
        )
        .orderBy(asc(uses.collection), asc(uses.id)),
    ]);
    return { revision: onlyRow(states).number, users };
  }

  /** Of each table the rows with one of these ids, or else all of them. */
  #items(idsOf: (collection: Collection) => SQL | undefined): ItemQueries {
    const isIn = (collection: Collection): SQL | undefined => {
      const ids = idsOf(collection);
      return ids && sql`${tables[collection].id} IN ${ids}`;
    };
    const db = this.#db;
    return [
      db
        .select()
        .from(equipment)
        .where(isIn("equipment"))
        .orderBy(asc(equipment.position)),
      db
        .select()
        .from(exercises)
        .where(isIn("exercises"))
        .orderBy(asc(exercises.position)),
      db
        .select()
        .from(blocks)
        .where(isIn("blocks"))
        .orderBy(asc(blocks.position)),
      db
        .select()
        .from(workouts)
        .where(isIn("workouts"))
        .orderBy(asc(workouts.position)),
    ];
  }

  /** Null when something else was written since that revision. */
  async save(
    collection: Collection,
    id: string,
    draft: Draft,
    since: number,
  ): Promise<Item | null> {
    const table = tables[collection];
    const updatedAt = new Date().toISOString();
    const saved = await this.#write(
      since,
      this.#db
        .insert(table)
        .values({
          ...draft,
          id,
          createdAt: updatedAt,
          updatedAt,
        } as typeof table.$inferInsert)
        .onConflictDoUpdate({ target: table.id, set: { ...draft, updatedAt } })
        .returning(),
    );
    return saved?.[0] ?? null;
  }

  /** False when something else was written since that revision. */
  async delete(
    collection: Collection,
    id: string,
    since: number,
  ): Promise<boolean> {
    const table = tables[collection];
    const deleted = await this.#write(
      since,
      this.#db.delete(table).where(eq(table.id, id)).returning(),
    );
    return deleted !== null;
  }

  /**
   * D1 undoes a batch when a part fails, and the number is never null. The triggers raise it.
   */
  async #write(
    since: number,
    change: BatchItem<"sqlite">,
  ): Promise<Item[] | null> {
    try {
      const results: unknown[] = await this.#db.batch([
        this.#db.update(revision).set({
          number: sql`CASE WHEN ${revision.number} = ${since} THEN ${since} END`,
        }),
        change,
      ]);
      return results[1] as Item[];
    } catch (error) {
      if (isOutdated(error)) {
        return null;
      }
      throw error;
    }
  }
}

function libraryOf([equipment, exercises, blocks, workouts]: Rows): Library {
  return { equipment, exercises, blocks, workouts };
}

function onlyRow<T>([found]: readonly T[]): T {
  if (found === undefined) {
    throw new Error("The table `revision` has lost its row.");
  }
  return found;
}

function isOutdated(error: unknown): boolean {
  return (
    error instanceof Error &&
    (error.message.includes("NOT NULL constraint failed: revision.number") ||
      isOutdated(error.cause))
  );
}
