// Types for what vite-plugin-elm exports from an .elm import.
declare module "*.elm" {
  export type Cue = "countdown" | "go" | "rest" | "finished";

  /** What the phone shows of the clock, with times as in `Date.now()`. */
  export interface ShownClock {
    readonly readings: readonly {
      readonly from: number;
      readonly phase: "getReady" | "work" | "rest";
      readonly title: string;
      readonly detail: string;
      readonly zero: number;
      readonly countsDown: boolean;
    }[];
    readonly cues: readonly { readonly at: number; readonly cue: Cue }[];
    /** Null while it is paused. */
    readonly endsAt: number | null;
  }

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
      | "openingPreview"
      | "previewFailed"
      | "needsNewApp"
      | "updateReady"
      | "waitsForRestart";
    /** The name of the preview, or null when it is about a release. */
    readonly preview: string | null;
  }

  /** `Settings/Look.elm` knows which there are. Null when nothing is saved. */
  export interface LookIds {
    readonly appearance: string | null;
    readonly theme: string | null;
  }

  /** `Library/Storage.elm` reads them. */
  export interface Saved {
    readonly library: unknown;
    readonly own: unknown;
    readonly choices: unknown;
    readonly history: unknown;
    readonly filter: unknown;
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
    readonly reachCue: {
      subscribe: (callback: (cue: Cue) => void) => void;
    };
    readonly showOnPhone: {
      subscribe: (callback: (clock: ShownClock | null) => void) => void;
    };
    readonly pausesOnPhone: {
      send: (at: number) => void;
    };
    readonly resumesOnPhone: {
      send: (at: number) => void;
    };
    readonly wearLook: {
      subscribe: (
        callback: (look: {
          readonly appearance: string;
          readonly theme: string;
        }) => void,
      ) => void;
    };
    readonly wearPlatformId: {
      subscribe: (callback: (platform: string) => void) => void;
    };
    readonly save: {
      subscribe: (
        callback: (file: {
          readonly name: string;
          readonly content: unknown;
        }) => void,
      ) => void;
    };
    readonly saveFailures: {
      send: (nothing: null) => void;
    };
    readonly libraryDownloads: {
      send: (download: unknown) => void;
    };
  }

  export const Elm: {
    readonly Main: {
      init: (options: {
        readonly flags: {
          readonly look: LookIds;
          /** Null when it is not one with a look of its own. */ readonly platform:
            string | null;
          readonly saved: Saved;
        };
      }) => {
        readonly ports: Ports;
      };
    };
    /** Compiled by itself, for the server. */
    readonly Library: {
      readonly Check: {
        init: () => {
          readonly ports: {
            readonly libraries: { send: (library: unknown) => void };
            readonly problems: {
              subscribe: (
                callback: (
                  problems: readonly {
                    readonly collection: string;
                    readonly id: string;
                    readonly detail: string;
                  }[],
                ) => void,
              ) => void;
            };
          };
        };
      };
    };
  };
}
