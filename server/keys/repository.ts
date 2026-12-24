import { and, eq, isNull } from "drizzle-orm";
import type { DrizzleD1Database } from "drizzle-orm/d1";
import { keys } from "../tables.ts";

export class KeyRepository {
  readonly #db: DrizzleD1Database;

  constructor(db: DrizzleD1Database) {
    this.#db = db;
  }

  /** Null for a key that is revoked. */
  async nameOf(hash: string): Promise<string | null> {
    const found = await this.#db
      .select({ name: keys.name })
      .from(keys)
      .where(and(eq(keys.hash, hash), isNull(keys.revokedAt)))
      .get();
    return found?.name ?? null;
  }
}
