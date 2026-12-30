// Written by `native/write-commands.ts`, from the Rust and the Kotlin in `src-tauri`.
import type { Channel } from "@tauri-apps/api/core";

export interface BuildInfo {
  readonly commit: string;
  readonly builtAt: number;
  readonly nativeCommit: string;
  readonly nativeChangedAt: number;
  readonly nativeApiVersion: number;
  readonly preview: string | null;
}

export interface Status {
  readonly apk: BuildInfo;
  readonly followsMain: boolean;
  readonly newestBuildSeen: number;
  readonly preview: string | null;
}

export type Rejected =
  | "badSignature"
  | "unreadable"
  | "needsNewApp"
  | "wrongKind"
  | "notNewer"
  | "noStorage";

export type NotSaved = "badName" | "noStorage";

export interface ShownClock {
  readonly readings: readonly Reading[];
  readonly cues: readonly Cue[];
  readonly endsAt: number | null;
}

export interface Reading {
  readonly from: number;
  readonly phase: string;
  readonly title: string;
  readonly detail: string;
  readonly zero: number;
  readonly countsDown: boolean;
  readonly roundToEnd: RoundToEnd | null;
}

export interface RoundToEnd {
  readonly number: number;
  readonly label: string;
}

export interface Cue {
  readonly at: number;
  readonly tone: Tone;
}

export interface Tone {
  readonly hertz: number;
  readonly seconds: number;
}

export interface Listener {
  readonly presses: Channel<never>;
}

export interface Worn {
  readonly dark: boolean;
}

export interface BehindClock {
  readonly hidden: boolean;
}

/** `args` is null for a command that takes nothing. */
export interface Commands {
  readonly build_status: { readonly args: null; readonly returns: Status };
  readonly confirm_started: { readonly args: null; readonly returns: null };
  readonly install_update: {
    readonly args: { readonly signed: string };
    readonly returns: null;
  };
  readonly show_installed: { readonly args: null; readonly returns: null };
  readonly start_preview: {
    readonly args: { readonly signed: string };
    readonly returns: null;
  };
  readonly load_saved: {
    readonly args: { readonly name: string };
    readonly returns: string | null;
  };
  readonly save: {
    readonly args: { readonly name: string; readonly text: string };
    readonly returns: null;
  };
  readonly "plugin:clock|listen": {
    readonly args: Listener;
    readonly returns: null;
  };
  readonly "plugin:clock|show": {
    readonly args: ShownClock;
    readonly returns: null;
  };
  readonly "plugin:clock|stop": { readonly args: null; readonly returns: null };
  readonly "plugin:clock|play": { readonly args: Tone; readonly returns: null };
  readonly "plugin:bars|wear": { readonly args: Worn; readonly returns: null };
  readonly "plugin:bars|hide": {
    readonly args: BehindClock;
    readonly returns: null;
  };
}
