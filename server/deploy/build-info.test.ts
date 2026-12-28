import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import type { BuildInfo } from "../../src/Main.elm";

const typesInRust: Record<string, string> = {
  string: "String",
  number: "u(32|64)",
  object: "Option<String>",
};

/** A phone cannot install a build that Rust cannot read. This looks from here, as a change in `src-tauri` makes a new APK. */
void test("Rust reads what TypeScript says about a build", () => {
  const info: BuildInfo = {
    commit: "",
    builtAt: 0,
    nativeCommit: "",
    nativeChangedAt: 0,
    nativeApiVersion: 0,
    preview: null,
  };
  const rust = readFileSync("src-tauri/src/builds/bundle.rs", "utf8");
  const [, struct = ""] = /pub struct BuildInfo \{(.*?)\n\}/s.exec(rust) ?? [];
  const inRust = Object.fromEntries(
    [...struct.matchAll(/pub (\w+): (.+),/g)].map(([, name = "", type]) => [
      name.replace(/_(\w)/g, (_, letter: string) => letter.toUpperCase()),
      type,
    ]),
  );
  assert.deepEqual(Object.keys(inRust), Object.keys(info));
  for (const [name, value] of Object.entries(info)) {
    assert.match(
      inRust[name] ?? "",
      new RegExp(`^${typesInRust[typeof value] ?? ""}$`),
      name,
    );
  }
});
