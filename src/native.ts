import { invoke } from "@tauri-apps/api/core";
import type { Commands } from "./commands.d.ts";

type Args<Name extends keyof Commands> = Commands[Name]["args"] extends null
  ? []
  : [args: Commands[Name]["args"]];

/** Calls Rust, or the Kotlin of a plugin. It rejects with the error that the command returns. */
export async function call<Name extends keyof Commands>(
  name: Name,
  ...[args]: Args<Name>
): Promise<Commands[Name]["returns"]> {
  return invoke(name, { ...args });
}
