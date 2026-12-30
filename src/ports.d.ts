// Written by `review/src/PortsInTypeScript.elm`.
declare module "*.elm" {
  export interface ElmPorts {
    readonly acceptUpdate: FromElm<null>;
    readonly closePreview: FromElm<null>;
    readonly forgetPreview: FromElm<string>;
    readonly hideBars: FromElm<boolean>;
    readonly ids: FromElm<{
      readonly kinds: readonly string[];
      readonly styles: readonly string[];
      readonly companies: readonly string[];
      readonly zones: readonly string[];
      readonly muscles: readonly string[];
    }>;
    readonly libraries: ToElm<unknown>;
    readonly libraryDownloads: ToElm<unknown>;
    readonly needsNewApp: ToElm<string | null>;
    readonly openPreview: FromElm<string>;
    readonly openingPreview: ToElm<string>;
    readonly pausesOnPhone: ToElm<number>;
    readonly playTone: FromElm<{
      readonly hertz: number;
      readonly seconds: number;
    }>;
    readonly previewFailed: ToElm<string>;
    readonly problems: FromElm<
      readonly {
        readonly collection: string;
        readonly id: string;
        readonly detail: string;
      }[]
    >;
    readonly reachTone: FromElm<{
      readonly hertz: number;
      readonly seconds: number;
    }>;
    readonly resumesOnPhone: ToElm<number>;
    readonly roundsDoneOnPhone: ToElm<{
      readonly at: number;
      readonly round: number;
    }>;
    readonly runningBuilds: ToElm<{
      readonly webApp: {
        readonly commit: string;
        readonly builtAt: number;
        readonly nativeCommit: string;
      };
      readonly apk: {
        readonly commit: string;
        readonly builtAt: number;
        readonly nativeCommit: string;
      } | null;
      readonly preview: {
        readonly name: string;
        readonly branch: string;
        readonly canBeLeft: boolean;
      } | null;
      readonly otherPreviews: readonly string[];
    }>;
    readonly save: FromElm<{
      readonly name: string;
      readonly content: unknown;
    }>;
    readonly saveFailures: ToElm<null>;
    readonly showOnPhone: FromElm<{
      readonly readings: readonly {
        readonly from: number;
        readonly phase: string;
        readonly title: string;
        readonly detail: string;
        readonly zero: number;
        readonly countsDown: boolean;
        readonly roundToEnd: {
          readonly number: number;
          readonly label: string;
        } | null;
      }[];
      readonly cues: readonly {
        readonly at: number;
        readonly tone: {
          readonly hertz: number;
          readonly seconds: number;
        };
      }[];
      readonly endsAt: number | null;
    } | null>;
    readonly updateReady: ToElm<string>;
    readonly waitsForRestart: ToElm<null>;
    readonly wearLook: FromElm<{
      readonly appearance: string;
      readonly theme: string;
      readonly platform: string;
    }>;
  }

  export interface ElmFlags {
    readonly LibraryCheck: null;
    readonly Main: {
      readonly look: {
        readonly appearance: string | null;
        readonly theme: string | null;
        readonly platform: string | null;
      };
      readonly saved: unknown;
      readonly window: {
        readonly width: number;
        readonly height: number;
      };
    };
  }
}
