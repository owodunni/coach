import type { KeyRepository } from "./repository.ts";
import { sha256 } from "../hash.ts";

export class KeyLogic {
  readonly #repository: KeyRepository;

  constructor(repository: KeyRepository) {
    this.#repository = repository;
  }

  /** Who the key belongs to. Null when it opens nothing. */
  async nameOf(key: string): Promise<string | null> {
    return this.#repository.nameOf(await sha256(key));
  }
}
