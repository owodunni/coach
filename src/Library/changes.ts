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
interface Item {
  readonly id: string;
  readonly position: number;
}
type Items = Map<string, Item>;

/**
 * Only after the last page, because until then a block can lack its exercise. Null when
 * nothing changed.
 */
export async function catchUp(
  known: Known | null,
  ask: Ask,
): Promise<Known | null> {
  // Also collections that only a newer server has.
  let collections = new Map<string, Items>(
    Object.entries({ ...known?.library }).map(([collection, items]) => [
      collection,
      new Map(items.map((item): [string, Item] => [item.id, item])),
    ]),
  );
  let { series, next } = known ?? { series: "", next: 0 };
  let hasChanged = false;
  for (let more = true; more;) {
    const page = await ask({ series, since: String(next) });
    if (page.since === 0) {
      hasChanged = true;
      collections = new Map(
        ["equipment", "exercises", "blocks", "workouts"].map((collection) => [
          collection,
          new Map<string, Item>(),
        ]),
      );
    }
    for (const { collection, id, item } of page.changes) {
      hasChanged = true;
      const items = collections.get(collection) ?? new Map<string, Item>();
      collections.set(collection, items);
      if (item === null) {
        items.delete(id);
      } else {
        items.set(id, item);
      }
    }
    ({ series, next, more } = page);
  }
  return hasChanged ? { library: libraryOf(collections), series, next } : null;
}

/** In the order they were added in, which the workout of the day follows. */
function libraryOf(collections: ReadonlyMap<string, Items>): Library {
  return Object.fromEntries(
    Array.from(collections, ([collection, items]) => [
      collection,
      [...items.values()].sort((a, b) => a.position - b.position),
    ]),
  ) as unknown as Library;
}
