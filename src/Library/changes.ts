import type { Changes, Library } from "../../server/library/repository.ts";

/** A library, and up to which change of the server it goes. `Sync.tla` models this. */
export interface Known {
  readonly library: Library;
  readonly series: string;
  readonly next: number;
}

type Ask = (known: {
  readonly series: string;
  readonly since: string;
}) => Promise<Changes>;
type Change = Pick<Changes["changes"][number], "collection" | "item">;

/**
 * Only after the last page, because until then a block can lack its exercise. Null when
 * nothing changed.
 */
export async function catchUp(
  known: Partial<Known> | null,
  ask: Ask,
): Promise<Known | null> {
  // Also of collections that only a newer server has.
  const latest = new Map<string, Change>();
  for (const [collection, items] of Object.entries({ ...known?.library })) {
    for (const item of items) {
      latest.set(`${collection}/${item.id}`, { collection, item } as Change);
    }
  }
  let { series = "", next = 0 } = known ?? {};
  let hasChanged = false;
  for (let more = true; more;) {
    const page = await ask({ series, since: String(next) });
    if (page.since === 0) {
      latest.clear();
    }
    for (const change of page.changes) {
      latest.set(`${change.collection}/${change.id}`, change);
    }
    hasChanged ||= page.since === 0 || page.changes.length > 0;
    ({ series, next, more } = page);
  }
  return hasChanged ? { library: libraryOf(latest), series, next } : null;
}

/** In the order they were added in, which the workout of the day follows. */
function libraryOf(latest: ReadonlyMap<string, Change>): Library {
  // Without groups, as from an older server, the app uses its own.
  const library: Record<string, NonNullable<Change["item"]>[]> = {
    equipment: [],
    exercises: [],
    blocks: [],
    workouts: [],
  };
  for (const { collection, item } of latest.values()) {
    if (item !== null) {
      (library[collection] ??= []).push(item);
    }
  }
  for (const items of Object.values(library)) {
    items.sort((a, b) => a.position - b.position);
  }
  return library as unknown as Library;
}
