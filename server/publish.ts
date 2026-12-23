import type { Check, Unreadable } from "./check.ts";
import {
  type Collection,
  collections,
  type Item,
  type Ledger,
  type Library,
  type NewEntry,
  type Publication,
} from "./ledger.ts";
import { Problem } from "./problem.ts";

/** What one key may add in 24 hours, so that a leaked one cannot fill the database. */
export const entriesPerDay = 200;
const day = 24 * 60 * 60 * 1000;

/** Who asks, and which attempt this is: asking twice must not publish twice. */
export interface Order {
  readonly publishedBy: string;
  readonly idempotencyKey: string;
  readonly fingerprint: string;
}

export interface Receipt {
  readonly publication: Publication;
  readonly replayed: boolean;
}

interface Request {
  readonly description: string;
  readonly entries: readonly RequestedEntry[];
}

type RequestedEntry = {
  readonly collection: Collection;
  readonly id: string;
  /** The version it was made from. Null for something new. */
  readonly replaces: number | null;
} & (
  | { readonly status: "active"; readonly content: unknown }
  | { readonly status: "retired" }
);

export async function publish(
  ledger: Ledger,
  check: Check,
  order: Order,
  body: unknown,
): Promise<Receipt> {
  const { description, entries } = readRequest(body);
  return once(ledger, order, async () => {
    const library = await ledger.library();
    return add(ledger, check, library, order, {
      description,
      reverses: null,
      entries: entries.map((entry) => nextVersion(library, entry)),
    });
  });
}

/** Puts back what the publication replaced, as a publication of its own. */
export async function reverse(
  ledger: Ledger,
  check: Check,
  order: Order,
  id: string,
): Promise<Receipt> {
  return once(ledger, order, async () => {
    const reversed = await ledger.publication(id);
    if (reversed === null) {
      throw new Problem(404, "not-found", `There is no publication ${id}.`);
    }
    if (reversed.reversedBy !== null) {
      throw new Problem(
        409,
        "already-reversed",
        `${reversed.reversedBy} reversed it before.`,
      );
    }
    const entries = await Promise.all(
      reversed.entries.map(async (entry): Promise<NewEntry> => {
        const versions = await ledger.versions(entry.collection, entry.id);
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
    );
    return add(ledger, check, await ledger.library(), order, {
      description: `Reverses “${reversed.description}”`,
      reverses: id,
      entries,
    });
  });
}

async function once(
  ledger: Ledger,
  order: Order,
  run: () => Promise<Publication>,
): Promise<Receipt> {
  const before = await findReplay(ledger, order);
  if (before !== null) {
    return before;
  }
  try {
    return { publication: await run(), replayed: false };
  } catch (error) {
    // The same request, sent twice at the same moment, may have won.
    const winner = await findReplay(ledger, order);
    if (winner !== null) {
      return winner;
    }
    throw error;
  }
}

async function findReplay(
  ledger: Ledger,
  { publishedBy, idempotencyKey, fingerprint }: Order,
): Promise<Receipt | null> {
  const found = await ledger.publicationWithKey(publishedBy, idempotencyKey);
  if (found === null) {
    return null;
  }
  if (found.fingerprint !== fingerprint) {
    throw new Problem(
      422,
      "idempotency-key-reused",
      "This Idempotency-Key belongs to another request. Use a new one.",
    );
  }
  const publication = await ledger.publication(found.id);
  return publication === null ? null : { publication, replayed: true };
}

async function add(
  ledger: Ledger,
  check: Check,
  library: Library,
  order: Order,
  {
    description,
    reverses,
    entries,
  }: {
    readonly description: string;
    readonly reverses: string | null;
    readonly entries: readonly NewEntry[];
  },
): Promise<Publication> {
  const now = new Date();
  const since = new Date(now.getTime() - day).toISOString();
  const used = await ledger.entriesSince(order.publishedBy, since);
  if (used + entries.length > entriesPerDay) {
    throw new Problem(
      429,
      "daily-limit-reached",
      `A key can publish ${String(entriesPerDay)} entries in 24 hours, and this one has published ${String(used)}.`,
      { "Retry-After": "3600" },
    );
  }

  await refuseUnreadable(check, library, entries);

  const id = `pub_${crypto.randomUUID()}`;
  const publishedAt = now.toISOString();
  try {
    await ledger.add({
      ...order,
      id,
      publishedAt,
      description,
      reverses,
      entries,
    });
  } catch (error) {
    // Someone else published between our reading and our writing.
    if (/not the next version|UNIQUE constraint/.test(String(error))) {
      throw new Problem(
        409,
        "version-conflict",
        "Something else was published at the same moment. Read the current versions and try again.",
      );
    }
    throw error;
  }
  return {
    id,
    publishedAt,
    publishedBy: order.publishedBy,
    description,
    reverses,
    reversedBy: null,
    entries: entries.map(({ collection, id: item, version, status }) => ({
      collection,
      id: item,
      version,
      status,
    })),
  };
}

function nextVersion(library: Library, entry: RequestedEntry): NewEntry {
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
): Problem {
  return new Problem(
    409,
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

function readRequest(body: unknown): Request {
  if (!isRecord(body)) {
    throw invalid("Expecting an object.");
  }
  const { description, entries } = body;
  if (
    typeof description !== "string" ||
    description.trim() === "" ||
    description.length > 200
  ) {
    throw invalid("“description” says why, in 1 to 200 characters.");
  }
  if (!Array.isArray(entries) || entries.length < 1 || entries.length > 50) {
    throw invalid("“entries” is a list of 1 to 50 entries.");
  }
  const read = entries.map(readEntry);
  const names = read.map(({ collection, id }) => `${collection}/${id}`);
  if (new Set(names).size < names.length) {
    throw invalid("Two entries are about the same thing.");
  }
  return { description, entries: read };
}

function readEntry(entry: unknown): RequestedEntry {
  if (!isRecord(entry)) {
    throw invalid("An entry is an object.");
  }
  const { id, replaces, status, content } = entry;
  const collection = collections.find((name) => name === entry["collection"]);
  if (collection === undefined) {
    throw invalid("“collection” is “exercises”, “blocks” or “workouts”.");
  }
  if (typeof id !== "string" || !isId(id)) {
    throw invalid(
      "“id” is up to 60 lower-case letters, digits and single dashes. “new” and “own-…” are taken.",
    );
  }
  if (
    replaces !== null &&
    !(typeof replaces === "number" && Number.isInteger(replaces))
  ) {
    throw invalid(
      `“replaces” is the version of ${id} that you changed, or null when it is new.`,
    );
  }
  if (status === "active" && content !== undefined) {
    return { collection, id, replaces, status, content };
  }
  if (status === "retired" && content === undefined) {
    return { collection, id, replaces, status };
  }
  throw invalid(
    "“status” is “active”, with a “content”, or “retired”, without one.",
  );
}

/** The app has a page at `/workouts/new`, and names what its user makes `own-1`. */
function isId(id: string): boolean {
  return (
    id.length <= 60 &&
    /^[a-z0-9]+(-[a-z0-9]+)*$/.test(id) &&
    id !== "new" &&
    !id.startsWith("own-")
  );
}

function invalid(detail: string): Problem {
  return new Problem(422, "invalid-publication", detail);
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
