import { sha256 } from "../hash.ts";
import type { Check, Unreadable } from "../library/check.ts";
import type {
  Item,
  Library,
  LibraryRepository,
} from "../library/repository.ts";
import { Refusal } from "../refusal.ts";
import { type Collection, collections } from "../tables.ts";
import type {
  NewEntry,
  Publication,
  PublicationRepository,
} from "./repository.ts";

const publicationsPerPage = 20;
/** What one key may add in 24 hours, so that a leaked one cannot fill the database. */
export const entriesPerDay = 200;
const day = 24 * 60 * 60 * 1000;

/** Who asks, and which attempt this is: asking twice must not publish twice. */
export interface Order {
  readonly publishedBy: string;
  readonly idempotencyKey: string;
}

export interface Page {
  readonly publications: readonly Publication[];
  /** Null on the last page. */
  readonly nextBefore: string | null;
}

export interface Receipt {
  readonly publication: Publication;
  readonly replayed: boolean;
}

export interface Draft {
  readonly description: string;
  readonly entries: readonly DraftEntry[];
}

type DraftEntry = {
  readonly collection: Collection;
  readonly id: string;
  /** The version it was made from. Null for something new. */
  readonly replaces: number | null;
} & (
  | { readonly status: "active"; readonly content: unknown }
  | { readonly status: "retired" }
);

type Unpublished = Pick<Publication, "description" | "reverses"> & {
  readonly entries: readonly NewEntry[];
};

/** Adds to the ledger, when the app can read and run what comes out of it. */
export class PublicationLogic {
  readonly #repository: PublicationRepository;
  readonly #library: LibraryRepository;
  readonly #check: Check;

  constructor(
    repository: PublicationRepository,
    library: LibraryRepository,
    check: Check,
  ) {
    this.#repository = repository;
    this.#library = library;
    this.#check = check;
  }

  async find(id: string): Promise<Publication> {
    const publication = await this.#repository.find(id);
    if (publication === null) {
      throw new Refusal("not-found", `There is no publication ${id}.`);
    }
    return publication;
  }

  /** Newest first. */
  async page(before: string | null): Promise<Page> {
    const found = await this.#repository.list(publicationsPerPage + 1, before);
    const publications = found.slice(0, publicationsPerPage);
    return {
      publications,
      nextBefore:
        found.length > publicationsPerPage
          ? (publications.at(-1)?.id ?? null)
          : null,
    };
  }

  async publish(order: Order, draft: Draft): Promise<Receipt> {
    return this.#once(order, { publish: draft }, (library) => ({
      description: draft.description,
      reverses: null,
      entries: draft.entries.map((entry) => nextVersion(library, entry)),
    }));
  }

  /** Puts back what the publication replaced, as a publication of its own. */
  async reverse(order: Order, id: string): Promise<Receipt> {
    return this.#once(order, { reverse: id }, async () => {
      const reversed = await this.find(id);
      if (reversed.reversedBy !== null) {
        throw new Refusal(
          "already-reversed",
          `${reversed.reversedBy} reversed it before.`,
        );
      }
      return {
        description: `Reverses “${reversed.description}”`,
        reverses: id,
        entries: await Promise.all(
          reversed.entries.map(async (entry): Promise<NewEntry> => {
            const versions = await this.#library.versions(
              entry.collection,
              entry.id,
            );
            const [current] = versions;
            if (current?.version !== entry.version) {
              throw changedSince(entry, current);
            }
            const before = versions.find(
              ({ version }) => version === entry.version - 1,
            );
            return {
              collection: entry.collection,
              id: entry.id,
              version: entry.version + 1,
              status: before?.status ?? "retired",
              content: (before ?? current).content,
            };
          }),
        ),
      };
    });
  }

  async #once(
    order: Order,
    request: unknown,
    prepare: (library: Library) => Unpublished | Promise<Unpublished>,
  ): Promise<Receipt> {
    const fingerprint = await sha256(JSON.stringify(request));
    const before = await this.#findReplay(order, fingerprint);
    if (before !== null) {
      return before;
    }
    try {
      const library = await this.#library.library();
      return {
        publication: await this.#add(
          order,
          fingerprint,
          library,
          await prepare(library),
        ),
        replayed: false,
      };
    } catch (error) {
      // The same request, sent twice at the same moment, may have won.
      const winner = await this.#findReplay(order, fingerprint);
      if (winner !== null) {
        return winner;
      }
      throw error;
    }
  }

  async #findReplay(
    { publishedBy, idempotencyKey }: Order,
    fingerprint: string,
  ): Promise<Receipt | null> {
    const found = await this.#repository.findByIdempotencyKey(
      publishedBy,
      idempotencyKey,
    );
    if (found === null) {
      return null;
    }
    if (found.fingerprint !== fingerprint) {
      throw new Refusal(
        "idempotency-key-reused",
        "This Idempotency-Key belongs to another request. Use a new one.",
      );
    }
    const publication = await this.#repository.find(found.id);
    return publication === null ? null : { publication, replayed: true };
  }

  async #add(
    order: Order,
    fingerprint: string,
    library: Library,
    { description, reverses, entries }: Unpublished,
  ): Promise<Publication> {
    const now = new Date();
    const since = new Date(now.getTime() - day).toISOString();
    const used = await this.#repository.countEntriesSince(
      order.publishedBy,
      since,
    );
    if (used + entries.length > entriesPerDay) {
      throw new Refusal(
        "daily-limit-reached",
        `A key can publish ${String(entriesPerDay)} entries in 24 hours, and this one has published ${String(used)}.`,
      );
    }

    await refuseUnreadable(this.#check, library, entries);

    const publication = {
      id: `pub_${crypto.randomUUID()}`,
      publishedAt: now.toISOString(),
      publishedBy: order.publishedBy,
      description,
      reverses,
    };
    const added = await this.#repository.add({
      ...publication,
      idempotencyKey: order.idempotencyKey,
      fingerprint,
      entries,
    });
    if (!added) {
      throw new Refusal(
        "version-conflict",
        "Something else was published at the same moment. Read the current versions and try again.",
      );
    }
    return {
      ...publication,
      reversedBy: null,
      entries: entries.map(({ collection, id, version, status }) => ({
        collection,
        id,
        version,
        status,
      })),
    };
  }
}

function nextVersion(library: Library, entry: DraftEntry): NewEntry {
  const { collection, id, replaces, status } = entry;
  const current = library[collection].find((item) => item.id === id);
  if ((current?.version ?? null) !== replaces) {
    throw changedSince(entry, current);
  }
  if (status === "active") {
    return {
      collection,
      id,
      version: (replaces ?? 0) + 1,
      status,
      content: entry.content,
    };
  }
  if (current === undefined) {
    throw invalid(`${collection}/${id} does not exist, so it cannot retire.`);
  }
  return {
    collection,
    id,
    version: current.version + 1,
    status,
    content: current.content,
  };
}

function changedSince(
  { collection, id }: { readonly collection: string; readonly id: string },
  current: Item | undefined,
): Refusal {
  return new Refusal(
    "version-conflict",
    current === undefined
      ? `${collection}/${id} does not exist yet. For something new, “replaces” is null.`
      : `${collection}/${id} is at version ${String(current.version)}. Read it, and make your change to that.`,
  );
}

/** Also for what others published: an exercise can break a block that uses it. */
async function refuseUnreadable(
  check: Check,
  library: Library,
  entries: readonly NewEntry[],
): Promise<void> {
  const isPublished = ({ collection, id }: Unreadable): boolean =>
    entries.some((entry) => entry.collection === collection && entry.id === id);

  const after = await check(withEntries(library, entries));
  if (after.length === 0) {
    return;
  }
  const before = after.every(isPublished) ? [] : await check(library);
  const broken = after.filter(
    (found) =>
      isPublished(found) ||
      !before.some(
        ({ collection, id }) =>
          collection === found.collection && id === found.id,
      ),
  );
  if (broken.length > 0) {
    throw invalid(
      broken
        .map(
          ({ collection, id, detail }) =>
            `${collection}/${id}: ${detail.slice(0, 1000)}`,
        )
        .join("\n"),
    );
  }
}

function withEntries(library: Library, entries: readonly NewEntry[]): unknown {
  const changed = (collection: Collection): unknown[] => {
    const added = entries.filter((entry) => entry.collection === collection);
    return [
      ...library[collection].filter(
        ({ id }) => !added.some((entry) => entry.id === id),
      ),
      ...added,
    ];
  };
  return Object.fromEntries(
    collections.map((collection) => [collection, changed(collection)]),
  );
}

function invalid(detail: string): Refusal {
  return new Refusal("invalid-publication", detail);
}
