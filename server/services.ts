import type { DrizzleD1Database } from "drizzle-orm/d1";
import { KeyLogic } from "./keys/logic.ts";
import { KeyRepository } from "./keys/repository.ts";
import type { Check } from "./library/check.ts";
import { LibraryLogic } from "./library/logic.ts";
import { LibraryRepository } from "./library/repository.ts";
import { PublicationLogic } from "./publications/logic.ts";
import { PublicationRepository } from "./publications/repository.ts";

/** What the routes can ask for. */
export interface Services {
  readonly keys: KeyLogic;
  readonly library: LibraryLogic;
  readonly publications: PublicationLogic;
}

export function servicesWith(db: DrizzleD1Database, check: Check): Services {
  const library = new LibraryRepository(db);
  return {
    keys: new KeyLogic(new KeyRepository(db)),
    library: new LibraryLogic(library),
    publications: new PublicationLogic(
      new PublicationRepository(db),
      library,
      check,
    ),
  };
}
