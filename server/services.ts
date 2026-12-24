import type { DrizzleD1Database } from "drizzle-orm/d1";
import { Authentication } from "./logic/authentication.ts";
import type { Check } from "./logic/check.ts";
import { Publishing } from "./logic/publishing.ts";
import { Reading } from "./logic/reading.ts";
import { ItemRepository } from "./repositories/items.ts";
import { KeyRepository } from "./repositories/keys.ts";
import { PublicationRepository } from "./repositories/publications.ts";

/** What the routes can ask for. */
export interface Services {
  readonly authentication: Authentication;
  readonly reading: Reading;
  readonly publishing: Publishing;
}

export function servicesWith(db: DrizzleD1Database, check: Check): Services {
  const items = new ItemRepository(db);
  const publications = new PublicationRepository(db);
  return {
    authentication: new Authentication(new KeyRepository(db)),
    reading: new Reading(items, publications),
    publishing: new Publishing(items, publications, check),
  };
}
