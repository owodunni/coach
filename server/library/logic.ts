import type { Elm as ElmModules } from "../../src/Library/Check.elm";
import type {
  Collection,
  Draft,
  Item,
  Library,
  LibraryRepository,
} from "./repository.ts";

export { companies, equipmentGroups, kinds, zones } from "../schema.ts";
export type { Collection, Draft };

interface Problem {
  readonly collection: string;
  readonly id: string;
  readonly detail: string;
}

/** Says what the app could not read or run. */
export type Check = (library: unknown) => Promise<readonly Problem[]>;

/** Asks the code of the app itself: `src/Library/Check.elm`. */
export function checkWith(elm: Pick<typeof ElmModules, "Library">): Check {
  return (library) =>
    new Promise((resolve) => {
      const { ports } = elm.Library.Check.init();
      ports.problems.subscribe(resolve);
      ports.libraries.send(library);
    });
}

/** Why the library does not do what someone asked. */
export class Refusal extends Error {
  readonly reason: "not-found" | "outdated" | "in-use" | "unreadable";

  constructor(reason: Refusal["reason"], detail: string) {
    super(detail);
    this.reason = reason;
  }
}

/** `Library.tla` checks what happens when two requests change it at the same moment. */
export class LibraryLogic {
  readonly #repository: LibraryRepository;
  readonly #check: Check;

  constructor(repository: LibraryRepository, check: Check) {
    this.#repository = repository;
    this.#check = check;
  }

  async all(): Promise<Library> {
    return (await this.#repository.read()).library;
  }

  async find(collection: Collection, id: string): Promise<Item> {
    return existing(await this.all(), collection, id);
  }

  /** Adds it, or replaces the whole of it. */
  async save(
    collection: Collection,
    id: string,
    draft: Draft,
  ): Promise<{ item: Item; isNew: boolean }> {
    const { library, revision } = await this.#repository.read();
    const problems = await this.#problemsWith(library, collection, id, [
      { ...draft, id },
    ]);
    if (problems !== "") {
      throw new Refusal("unreadable", problems);
    }
    const item = await this.#repository.save(collection, id, draft, revision);
    if (item === null) {
      throw outdated();
    }
    return { item, isNew: !library[collection].some((old) => old.id === id) };
  }

  async delete(collection: Collection, id: string): Promise<void> {
    const { library, revision } = await this.#repository.read();
    existing(library, collection, id);
    const problems = await this.#problemsWith(library, collection, id, []);
    if (problems !== "") {
      throw new Refusal("in-use", problems);
    }
    if (!(await this.#repository.delete(collection, id, revision))) {
      throw outdated();
    }
  }

  /**
   * What goes wrong when these take the place of the item, also elsewhere: an exercise
   * can break a block that uses it. Not what was wrong before.
   */
  async #problemsWith(
    library: Library,
    collection: Collection,
    id: string,
    replacement: readonly unknown[],
  ): Promise<string> {
    const after = await this.#check({
      ...library,
      [collection]: [
        ...library[collection].filter((item) => item.id !== id),
        ...replacement,
      ],
    });
    const before = after.length === 0 ? [] : await this.#check(library);
    return after
      .filter(
        (found) =>
          (found.collection === collection && found.id === id) ||
          !before.some(
            (old) => old.collection === found.collection && old.id === found.id,
          ),
      )
      .map((found) => `${found.collection}/${found.id}: ${found.detail}`)
      .join("\n");
  }
}

function existing(library: Library, collection: Collection, id: string): Item {
  const item = library[collection].find((found) => found.id === id);
  if (item === undefined) {
    throw new Refusal("not-found", `There is no ${collection}/${id}.`);
  }
  return item;
}

function outdated(): Refusal {
  return new Refusal(
    "outdated",
    "Something else changed at the same moment. Try again.",
  );
}
