import { and, desc, eq, max, min } from "drizzle-orm";
import type { DrizzleD1Database } from "drizzle-orm/d1";
import {
  type Collection,
  publications,
  type Status,
  versions,
} from "../tables.ts";

export interface Item {
  readonly id: string;
  readonly version: number;
  readonly status: Status;
  readonly publication: string;
  readonly publishedAt: string;
  readonly content: unknown;
}

export type Library = Readonly<Record<Collection, readonly Item[]>>;

const itemColumns = {
  id: versions.id,
  version: versions.version,
  status: versions.status,
  publication: versions.publication,
  publishedAt: publications.publishedAt,
  content: versions.content,
};

/** Reads the exercises, blocks and workouts. Only a publication adds them. */
export class LibraryRepository {
  readonly #db: DrizzleD1Database;

  constructor(db: DrizzleD1Database) {
    this.#db = db;
  }

  /** Its id names the state of the library. Null before the first. */
  async newestPublication(): Promise<string | null> {
    const newest = await this.#db
      .select({ id: publications.id })
      .from(publications)
      .orderBy(desc(publications.position))
      .limit(1)
      .get();
    return newest?.id ?? null;
  }

  /** In the order they were first published, which the workout of the day follows. */
  async library(): Promise<Library> {
    const newest = this.#db
      .select({
        collection: versions.collection,
        id: versions.id,
        version: max(versions.version).as("newest_version"),
        first: min(versions.position).as("first_position"),
      })
      .from(versions)
      .groupBy(versions.collection, versions.id)
      .as("newest");
    const rows = await this.#db
      .select({ collection: versions.collection, item: itemColumns })
      .from(newest)
      .innerJoin(
        versions,
        and(
          eq(versions.collection, newest.collection),
          eq(versions.id, newest.id),
          eq(versions.version, newest.version),
        ),
      )
      .innerJoin(publications, eq(publications.id, versions.publication))
      .orderBy(newest.first);
    const items = (collection: Collection): Item[] =>
      rows
        .filter((row) => row.collection === collection)
        .map((row) => row.item);
    return {
      exercises: items("exercises"),
      blocks: items("blocks"),
      workouts: items("workouts"),
    };
  }

  /** Newest first. */
  async versions(collection: Collection, id: string): Promise<Item[]> {
    return this.#db
      .select(itemColumns)
      .from(versions)
      .innerJoin(publications, eq(publications.id, versions.publication))
      .where(and(eq(versions.collection, collection), eq(versions.id, id)))
      .orderBy(desc(versions.version));
  }
}
