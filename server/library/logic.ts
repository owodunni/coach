import type { Elm as ElmModules } from "../../src/Library/Check.elm";
import type {
  Changes,
  Collection,
  Draft,
  Item,
  Library,
  LibraryRepository,
} from "./repository.ts";

export {
  companies,
  equipmentGroups,
  kinds,
  muscles,
  zones,
} from "../schema.ts";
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

/** So that a page takes a small part of the Worker's 10 ms, however long the library gets. */
const pageSize = 200;

/** `Library.tla` checks what happens when two requests change it at the same moment. */
export class LibraryLogic {
  readonly #repository: LibraryRepository;
  readonly #check: Check;

  constructor(repository: LibraryRepository, check: Check) {
    this.#repository = repository;
    this.#check = check;
  }

  async all(): Promise<Library> {
    return this.#repository.all();
  }

  async changesSince(series: string, number: number): Promise<Changes> {
    return this.#repository.changesSince(series, number, pageSize);
  }

  async list(collection: Collection): Promise<readonly Item[]> {
    return this.#repository.list(collection);
  }

  async find(collection: Collection, id: string): Promise<Item> {
    const item = await this.#repository.find(collection, id);
    if (item === undefined) {
      throw new Refusal("not-found", `There is no ${collection}/${id}.`);
    }
    return item;
  }

  /** Adds it, or replaces the whole of it. */
  async save(
    collection: Collection,
    id: string,
    draft: Draft,
  ): Promise<{ item: Item; isNew: boolean }> {
    const { library, revision } = await this.#repository.around(
      collection,
      id,
      draft,
    );
    const problems = await this.#problemsWith(library, collection, {
      ...draft,
      id,
    });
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
    const { users, revision } = await this.#repository.usersOf(collection, id);
    await this.find(collection, id);
    if (users.length > 0) {
      throw new Refusal(
        "in-use",
        users
          .map((user) => `${user.collection}/${user.id} uses it.`)
          .join("\n"),
      );
    }
    if (!(await this.#repository.delete(collection, id, revision))) {
      throw outdated();
    }
  }

  /**
   * What goes wrong when this takes the place of the item, also elsewhere: a block can break a
   * workout that uses it. Not what was wrong before, such as the substitutes that `around` left out.
   */
  async #problemsWith(
    around: Library,
    collection: Collection,
    replacement: { readonly id: string },
  ): Promise<string> {
    const { id } = replacement;
    const after = await this.#check({
      ...around,
      [collection]: [
        ...around[collection].filter((item) => item.id !== id),
        replacement,
      ],
    });
    const before = after.length === 0 ? [] : await this.#check(around);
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

function outdated(): Refusal {
  return new Refusal(
    "outdated",
    "Something else changed at the same moment. Try again.",
  );
}
