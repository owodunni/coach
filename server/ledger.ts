import type {
  D1Database,
  D1PreparedStatement,
} from "@cloudflare/workers-types";

export type Database = Pick<D1Database, "prepare" | "batch">;
/** In this order, because each is made of the one before. */
export const collections = ["exercises", "blocks", "workouts"] as const;
export type Collection = (typeof collections)[number];
type Status = "active" | "retired";

export interface Item {
  readonly id: string;
  readonly version: number;
  readonly status: Status;
  readonly publication: string;
  readonly publishedAt: string;
  readonly content: unknown;
}

export type Library = Readonly<Record<Collection, readonly Item[]>>;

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

export interface NewPublication {
  readonly id: string;
  readonly publishedAt: string;
  readonly publishedBy: string;
  readonly description: string;
  readonly reverses: string | null;
  readonly idempotencyKey: string;
  readonly fingerprint: string;
  readonly entries: readonly NewEntry[];
}

interface ItemRow extends Omit<Item, "content"> {
  readonly collection: Collection;
  readonly content: string;
}

type PublicationRow = Omit<Publication, "entries">;

const itemColumns = `v.collection, v.id, v.version, v.status, v.publication,
  p.published_at AS publishedAt, v.content`;

const publicationColumns = `p.id, p.published_at AS publishedAt,
  p.published_by AS publishedBy, p.description, p.reverses,
  (SELECT r.id FROM publications r WHERE r.reverses = p.id) AS reversedBy`;

/** The only code that touches the database. It can add, and nothing else. */
export class Ledger {
  readonly #db: Database;

  constructor(db: Database) {
    this.#db = db;
  }

  async newestPublication(): Promise<string | null> {
    return this.#db
      .prepare("SELECT id FROM publications ORDER BY position DESC LIMIT 1")
      .first<string>("id");
  }

  /** In the order they were first published, which the workout of the day follows. */
  async library(): Promise<Library> {
    const { results } = await this.#db
      .prepare(
        `SELECT ${itemColumns}
         FROM (SELECT collection, id, MAX(version) AS version, MIN(position) AS first
               FROM versions GROUP BY collection, id) current
         JOIN versions v USING (collection, id, version)
         JOIN publications p ON p.id = v.publication
         ORDER BY current.first`,
      )
      .all<ItemRow>();
    const items = (collection: Collection): Item[] =>
      results.filter((row) => row.collection === collection).map(toItem);
    return {
      exercises: items("exercises"),
      blocks: items("blocks"),
      workouts: items("workouts"),
    };
  }

  /** Newest first. */
  async versions(collection: Collection, id: string): Promise<Item[]> {
    const { results } = await this.#db
      .prepare(
        `SELECT ${itemColumns}
         FROM versions v JOIN publications p ON p.id = v.publication
         WHERE v.collection = ? AND v.id = ? ORDER BY v.version DESC`,
      )
      .bind(collection, id)
      .all<ItemRow>();
    return results.map(toItem);
  }

  async publication(id: string): Promise<Publication | null> {
    const row = await this.#db
      .prepare(
        `SELECT ${publicationColumns} FROM publications p WHERE p.id = ?`,
      )
      .bind(id)
      .first<PublicationRow>();
    return row === null ? null : this.#withEntries(row);
  }

  async publicationWithKey(
    publishedBy: string,
    idempotencyKey: string,
  ): Promise<{ id: string; fingerprint: string } | null> {
    return this.#db
      .prepare(
        `SELECT id, fingerprint FROM publications
         WHERE published_by = ? AND idempotency_key = ?`,
      )
      .bind(publishedBy, idempotencyKey)
      .first();
  }

  /** Newest first. */
  async publications(
    limit: number,
    before: string | null,
  ): Promise<Publication[]> {
    const { results } = await this.#db
      .prepare(
        `SELECT ${publicationColumns} FROM publications p
         WHERE ?1 IS NULL
            OR p.position < (SELECT position FROM publications WHERE id = ?1)
         ORDER BY p.position DESC LIMIT ?2`,
      )
      .bind(before, limit)
      .all<PublicationRow>();
    return Promise.all(results.map((row) => this.#withEntries(row)));
  }

  async entriesSince(publishedBy: string, time: string): Promise<number> {
    const count = await this.#db
      .prepare(
        `SELECT COUNT(*) AS count
         FROM publications p JOIN versions v ON v.publication = p.id
         WHERE p.published_by = ? AND p.published_at > ?`,
      )
      .bind(publishedBy, time)
      .first<number>("count");
    return count ?? 0;
  }

  /** All of it or nothing: D1 runs a batch as one transaction. */
  async add(publication: NewPublication): Promise<void> {
    await this.#db.batch([
      this.#db
        .prepare(
          `INSERT INTO publications
             (id, published_at, published_by, description, reverses, idempotency_key, fingerprint)
           VALUES (?, ?, ?, ?, ?, ?, ?)`,
        )
        .bind(
          publication.id,
          publication.publishedAt,
          publication.publishedBy,
          publication.description,
          publication.reverses,
          publication.idempotencyKey,
          publication.fingerprint,
        ),
      ...publication.entries.map(
        ({ collection, id, version, status, content }): D1PreparedStatement =>
          this.#db
            .prepare(
              `INSERT INTO versions
                 (publication, collection, id, version, status, content)
               VALUES (?, ?, ?, ?, ?, ?)`,
            )
            .bind(
              publication.id,
              collection,
              id,
              version,
              status,
              JSON.stringify(content),
            ),
      ),
    ]);
  }

  async nameOfKey(hash: string): Promise<string | null> {
    return this.#db
      .prepare("SELECT name FROM keys WHERE hash = ? AND revoked_at IS NULL")
      .bind(hash)
      .first<string>("name");
  }

  async #withEntries(row: PublicationRow): Promise<Publication> {
    const { results } = await this.#db
      .prepare(
        `SELECT collection, id, version, status FROM versions
         WHERE publication = ? ORDER BY position`,
      )
      .bind(row.id)
      .all<Entry>();
    return { ...row, entries: results };
  }
}

function toItem(row: ItemRow): Item {
  const { id, version, status, publication, publishedAt, content } = row;
  return {
    id,
    version,
    status,
    publication,
    publishedAt,
    content: JSON.parse(content) as unknown,
  };
}
