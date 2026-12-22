// Types for what vite-plugin-elm exports from an .elm import.
declare module "*.elm" {
  export type Cue = "countdown" | "go" | "rest" | "finished";

  export interface Ports {
    readonly playCue: {
      subscribe: (callback: (cue: Cue) => void) => void;
    };
  }

  export const Elm: {
    readonly Main: {
      init: () => { readonly ports: Ports };
    };
  };
}
