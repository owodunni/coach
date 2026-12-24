import type { Elm as ElmModules } from "../../src/Library/Check.elm";

export interface Unreadable {
  readonly collection: string;
  readonly id: string;
  readonly detail: string;
}

export type Check = (library: unknown) => Promise<readonly Unreadable[]>;

/** Reads a library with the code of the app itself: `src/Library/Check.elm`. */
export function checkWith(elm: Pick<typeof ElmModules, "Library">): Check {
  return (library) =>
    new Promise((resolve) => {
      const { ports } = elm.Library.Check.init();
      ports.problems.subscribe(resolve);
      ports.libraries.send(library);
    });
}
