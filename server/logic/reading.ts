import type { Item, ItemRepository, Library } from "../repositories/items.ts";
import type {
  Publication,
  PublicationRepository,
} from "../repositories/publications.ts";
import type { Collection } from "../repositories/schema.ts";
import { Refusal } from "./refusal.ts";

const publicationsPerPage = 20;

export interface PublishedLibrary extends Library {
  /** The newest publication, which names this state of the library. */
  readonly publication: string | null;
}

export interface Page {
  readonly publications: readonly Publication[];
  /** Null on the last page. */
  readonly nextBefore: string | null;
}

export class Reading {
  readonly #items: ItemRepository;
  readonly #publications: PublicationRepository;

  constructor(items: ItemRepository, publications: PublicationRepository) {
    this.#items = items;
    this.#publications = publications;
  }

  /**
   * The publication first: when one is added in between, the library is newer than its
   * name, and the next download gets it again. The other way around would hide it.
   */
  async library(): Promise<PublishedLibrary> {
    const publication = await this.#publications.newestId();
    return { publication, ...(await this.#items.library()) };
  }

  /** Newest first. */
  async versions(
    collection: Collection,
    id: string,
  ): Promise<readonly [Item, ...Item[]]> {
    const [newest, ...older] = await this.#items.versions(collection, id);
    if (newest === undefined) {
      throw new Refusal("not-found", `There is no ${collection}/${id}.`);
    }
    return [newest, ...older];
  }

  async publication(id: string): Promise<Publication> {
    const publication = await this.#publications.find(id);
    if (publication === null) {
      throw new Refusal("not-found", `There is no publication ${id}.`);
    }
    return publication;
  }

  async publications(before: string | null): Promise<Page> {
    const found = await this.#publications.list(
      publicationsPerPage + 1,
      before,
    );
    const publications = found.slice(0, publicationsPerPage);
    return {
      publications,
      nextBefore:
        found.length > publicationsPerPage
          ? (publications.at(-1)?.id ?? null)
          : null,
    };
  }
}
