// Types for what vite-plugin-elm exports from an .elm import.
declare module "*.elm" {
  export type Cue = "countdown" | "go" | "rest" | "finished";

  /** `BuildInfo` in `src-tauri/src/builds/bundle.rs`. */
  export interface BuildInfo {
    readonly commit: string;
    readonly builtAt: number;
    readonly nativeCommit: string;
    readonly nativeChangedAt: number;
    readonly nativeApiVersion: number;
    readonly preview: string | null;
  }

  export interface Notice {
    readonly kind:
      "openingPreview" | "previewFailed" | "needsNewApp" | "updateReady";
    /** The name of the preview, or null when it is about a release. */
    readonly preview: string | null;
  }

  export interface Ports {
    readonly buildNotices: {
      send: (notice: Notice) => void;
    };
    readonly runningBuilds: {
      send: (builds: {
        readonly webApp: BuildInfo;
        /** Null in a browser. */
        readonly apk: BuildInfo | null;
        readonly preview: {
          readonly name: string;
          readonly branch: string;
          /** False when it is all there is: in a browser, or its own APK. */
          readonly canBeLeft: boolean;
        } | null;
        /** The previews to switch to, newest first. */
        readonly otherPreviews: readonly string[];
      }) => void;
    };
    readonly acceptUpdate: {
      subscribe: (callback: () => void) => void;
    };
    readonly closePreview: {
      subscribe: (callback: () => void) => void;
    };
    readonly openPreview: {
      subscribe: (callback: (name: string) => void) => void;
    };
    readonly forgetPreview: {
      subscribe: (callback: (name: string) => void) => void;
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
