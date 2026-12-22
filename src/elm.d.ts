// Types for what vite-plugin-elm exports from an .elm import.
declare module "*.elm" {
  export type Cue = "countdown" | "go" | "rest" | "finished";

  export interface Notice {
    readonly kind:
      | "openingPreview"
      | "showingPreview"
      | "previewFailed"
      | "needsNewApp"
      | "updateReady";
    /** The number of the pull request, or null when it is about a release. */
    readonly preview: number | null;
  }

  export interface Ports {
    readonly buildNotices: {
      send: (notice: Notice) => void;
    };
    readonly acceptUpdate: {
      subscribe: (callback: () => void) => void;
    };
    readonly closePreview: {
      subscribe: (callback: () => void) => void;
    };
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
