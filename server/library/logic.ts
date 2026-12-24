import { Refusal } from "../refusal.ts";
import { type Collection, collections } from "../schema.ts";
import type { Item, Library, LibraryRepository } from "./repository.ts";

export { collections };

interface PublishedLibrary extends Library {
  /** The newest publication, which names this state of the library. */
  readonly publication: string | null;
}

export class LibraryLogic {
  readonly #repository: LibraryRepository;

  constructor(repository: LibraryRepository) {
    this.#repository = repository;
  }

  /**
   * The publication first: when one is added in between, the library is newer than its
   * name, and the next download gets it again. The other way around would hide it.
   */
  async library(): Promise<PublishedLibrary> {
    const publication = await this.#repository.newestPublication();
    return { publication, ...(await this.#repository.library()) };
  }

  /** Newest first. */
  async versions(
    collection: Collection,
    id: string,
  ): Promise<readonly [Item, ...Item[]]> {
    const [newest, ...older] = await this.#repository.versions(collection, id);
    if (newest === undefined) {
      throw new Refusal("not-found", `There is no ${collection}/${id}.`);
    }
    return [newest, ...older];
  }
}
