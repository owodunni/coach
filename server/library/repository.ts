import { asc, eq, sql } from "drizzle-orm";
import type { BatchItem } from "drizzle-orm/batch";
import type { DrizzleD1Database } from "drizzle-orm/d1";
import { blocks, equipment, exercises, revision, workouts } from "../schema.ts";

const tables = { equipment, exercises, blocks, workouts };

export interface Library {
  readonly equipment: readonly (typeof equipment.$inferSelect)[];
  readonly exercises: readonly (typeof exercises.$inferSelect)[];
  readonly blocks: readonly (typeof blocks.$inferSelect)[];
  readonly workouts: readonly (typeof workouts.$inferSelect)[];
}
export type Collection = keyof Library;
export type Item<C extends Collection = Collection> = Library[C][number];

/** An item without what the database and its address say. */
export type Draft<C extends Collection = Collection> = Omit<
  Item<C>,
  "position" | "id" | "createdAt" | "updatedAt"
>;

export class LibraryRepository {
  readonly #db: DrizzleD1Database;

  constructor(db: DrizzleD1Database) {
    this.#db = db;
  }

  /** In one batch, so that it is the library of one moment. */
  async read(): Promise<{ revision: number; library: Library }> {
    const [[found], ...items] = await this.#db.batch([
      this.#db.select().from(revision),
      this.#db.select().from(equipment).orderBy(asc(equipment.position)),
      this.#db.select().from(exercises).orderBy(asc(exercises.position)),
      this.#db.select().from(blocks).orderBy(asc(blocks.position)),
      this.#db.select().from(workouts).orderBy(asc(workouts.position)),
    ]);
    if (found === undefined) {
      throw new Error("The table `revision` has lost its row.");
    }
    return {
      revision: found.number,
      library: {
        equipment: items[0],
        exercises: items[1],
        blocks: items[2],
        workouts: items[3],
      },
    };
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

  /** D1 undoes a batch when a part fails, and the number is never null. */
  async #write(
    since: number,
    change: BatchItem<"sqlite">,
  ): Promise<Item[] | null> {
    try {
      const results: unknown[] = await this.#db.batch([
        this.#db.update(revision).set({
          number: sql`CASE WHEN ${revision.number} = ${since} THEN ${since + 1} END`,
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

function isOutdated(error: unknown): boolean {
  return (
    error instanceof Error &&
    (error.message.includes("NOT NULL constraint failed: revision.number") ||
      isOutdated(error.cause))
  );
}
