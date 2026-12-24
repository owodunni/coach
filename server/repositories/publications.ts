import {
  and,
  asc,
  count,
  desc,
  eq,
  gt,
  inArray,
  lt,
  type SQL,
} from "drizzle-orm";
import type { DrizzleD1Database } from "drizzle-orm/d1";
import { alias } from "drizzle-orm/sqlite-core";
import {
  type Collection,
  publications,
  type Status,
  versions,
} from "./schema.ts";

interface Entry {
  readonly collection: Collection;
  readonly id: string;
  readonly version: number;
  readonly status: Status;
}

export interface NewEntry extends Entry {
  readonly content: unknown;
}

export interface Publication {
  readonly id: string;
  readonly publishedAt: string;
  readonly publishedBy: string;
  readonly description: string;
  readonly reverses: string | null;
  readonly reversedBy: string | null;
  readonly entries: readonly Entry[];
}

export interface NewPublication extends Omit<
  Publication,
  "reversedBy" | "entries"
> {
  readonly idempotencyKey: string;
  readonly fingerprint: string;
  readonly entries: readonly NewEntry[];
}

/** The ledger. It can add, and nothing else. */
export class PublicationRepository {
  readonly #db: DrizzleD1Database;

  constructor(db: DrizzleD1Database) {
    this.#db = db;
  }

  async newestId(): Promise<string | null> {
    const newest = await this.#db
      .select({ id: publications.id })
      .from(publications)
      .orderBy(desc(publications.position))
      .limit(1)
      .get();
    return newest?.id ?? null;
  }

  async find(id: string): Promise<Publication | null> {
    const [found] = await this.#read(eq(publications.id, id), 1);
    return found ?? null;
  }

  /** Newest first. Nothing when there is no publication `before`. */
  async list(limit: number, before: string | null): Promise<Publication[]> {
    const position = this.#db
      .select({ position: publications.position })
      .from(publications)
      .where(eq(publications.id, before ?? ""));
    return this.#read(
      before === null ? undefined : lt(publications.position, position),
      limit,
    );
  }

  async findByIdempotencyKey(
    publishedBy: string,
    idempotencyKey: string,
  ): Promise<{ id: string; fingerprint: string } | null> {
    const found = await this.#db
      .select({ id: publications.id, fingerprint: publications.fingerprint })
      .from(publications)
      .where(
        and(
          eq(publications.publishedBy, publishedBy),
          eq(publications.idempotencyKey, idempotencyKey),
        ),
      )
      .get();
    return found ?? null;
  }

  async countEntriesSince(publishedBy: string, time: string): Promise<number> {
    const found = await this.#db
      .select({ entries: count() })
      .from(publications)
      .innerJoin(versions, eq(versions.publication, publications.id))
      .where(
        and(
          eq(publications.publishedBy, publishedBy),
          gt(publications.publishedAt, time),
        ),
      )
      .get();
    return found?.entries ?? 0;
  }

  /**
   * All of it or nothing: D1 runs a batch as one transaction. False when someone else
   * published one of these versions first, or the same request.
   */
  async add({ entries, ...publication }: NewPublication): Promise<boolean> {
    try {
      await this.#db.batch([
        this.#db.insert(publications).values(publication),
        ...entries.map((entry) =>
          this.#db
            .insert(versions)
            .values({ ...entry, publication: publication.id }),
        ),
      ]);
      return true;
    } catch (error) {
      if (isTaken(error)) {
        return false;
      }
      throw error;
    }
  }

  async #read(where: SQL | undefined, limit: number): Promise<Publication[]> {
    const reversals = alias(publications, "reversals");
    const found = await this.#db
      .select({
        id: publications.id,
        publishedAt: publications.publishedAt,
        publishedBy: publications.publishedBy,
        description: publications.description,
        reverses: publications.reverses,
        reversedBy: reversals.id,
      })
      .from(publications)
      .leftJoin(reversals, eq(reversals.reverses, publications.id))
      .where(where)
      .orderBy(desc(publications.position))
      .limit(limit);
    const entries = await this.#db
      .select({
        publication: versions.publication,
        entry: {
          collection: versions.collection,
          id: versions.id,
          version: versions.version,
          status: versions.status,
        },
      })
      .from(versions)
      .where(
        inArray(
          versions.publication,
          found.map(({ id }) => id),
        ),
      )
      .orderBy(asc(versions.position));
    return found.map((publication) => ({
      ...publication,
      entries: entries
        .filter((row) => row.publication === publication.id)
        .map((row) => row.entry),
    }));
  }
}

/** By a rule of the database: a unique column, or the trigger that counts versions. */
function isTaken(error: unknown): boolean {
  return (
    error instanceof Error &&
    (/not the next version|UNIQUE constraint/.test(error.message) ||
      isTaken(error.cause))
  );
}
