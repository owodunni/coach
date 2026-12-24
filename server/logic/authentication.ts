import type { KeyRepository } from "../repositories/keys.ts";
import { sha256 } from "./hash.ts";

export class Authentication {
  readonly #keys: KeyRepository;

  constructor(keys: KeyRepository) {
    this.#keys = keys;
  }

  /** Who the key belongs to. Null when it opens nothing. */
  async nameOf(key: string): Promise<string | null> {
    return this.#keys.nameOf(await sha256(key));
  }
}
