// Writes `src/commands.d.ts`: what the Rust commands and the Kotlin plugins take and return,
// so that TypeScript checks every call. With `--check` it only tells whether that is up to date.
import { readFileSync, writeFileSync } from "node:fs";
import { format } from "prettier";

const written = "src/commands.d.ts";
const rust = ["builds/bundle.rs", "builds.rs", "saved.rs"]
  .map((file) => readFileSync(`src-tauri/src/${file}`, "utf8"))
  .join("\n");
const plugins = [
  ["clock", "ClockPlugin.kt"],
  ["bars", "BarsPlugin.kt"],
].map(([plugin = "", file = ""]) => ({
  plugin,
  source: readFileSync(
    `src-tauri/gen/android/app/src/main/java/com/owodunni/coach/${file}`,
    "utf8",
  ),
}));
const kotlin = plugins.map(({ source }) => source).join("\n");

type Fields = readonly (readonly [name: string, type: string])[];

function camelCase(name: string): string {
  return name.replace(/_(\w)/g, (_, letter: string) => letter.toUpperCase());
}

function record(fields: Fields): string {
  return `{ ${fields.map(([name, type]) => `readonly ${name}: ${type};`).join(" ")} }`;
}

/** The parts of a pattern that always match something. */
function matches(text: string, pattern: RegExp): string[][] {
  return [...text.matchAll(pattern)].map(([, ...parts]) =>
    parts.map((part: string | undefined) => part ?? ""),
  );
}

/** Each line of a type. One that this script cannot read is an error, not left out. */
function lines(body: string, pattern: RegExp): string[][] {
  return body
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line !== "" && !line.startsWith("//"))
    .map((line) => {
      const [parts] = matches(line, pattern);
      if (parts === undefined) {
        throw new Error(`Cannot read this line: ${line}`);
      }
      return parts;
    });
}

function fromRust(type: string): string {
  const [, option] = /^Option<(.+)>$/.exec(type) ?? [];
  if (option !== undefined) {
    return `${fromRust(option)} | null`;
  }
  switch (type) {
    case "":
    case "()":
      return "null";
    case "String":
    case "&str":
      return "string";
    case "bool":
      return "boolean";
    case "u32":
    case "u64":
      return "number";
    default:
      return known(type);
  }
}

function fromKotlin(type: string): string {
  if (type.endsWith("?")) {
    return `${fromKotlin(type.slice(0, -1))} | null`;
  }
  const [, item] = /^List<(.+)>$/.exec(type) ?? [];
  if (item !== undefined) {
    return `readonly (${fromKotlin(item)})[]`;
  }
  switch (type) {
    case "String":
    case '""':
      return "string";
    case "Boolean":
    case "false":
      return "boolean";
    case "Long":
    case "0":
    case "0L":
    case "Double":
    case "0.0":
      return "number";
    case "Channel":
      return "Channel<never>";
    default:
      return known(type);
  }
}

const structs = matches(
  rust,
  /#\[derive\([^\]]*\bSerialize\b[^\]]*\)\]\n#\[serde\(rename_all = "camelCase"\)\]\npub struct (\w+) \{\n(.*?)\n\}/gs,
).map(
  ([name = "", body = ""]) =>
    [
      name,
      lines(body, /^(?:pub )?(\w+): (.+),$/g).map(
        ([field = "", type = ""]) => [camelCase(field), type] as const,
      ),
    ] as const,
);

const enums = matches(
  rust,
  /#\[derive\([^\]]*\bSerialize\b[^\]]*\)\]\n#\[serde\(rename_all = "camelCase"\)\]\npub enum (\w+) \{\n(.*?)\n\}/gs,
).map(
  ([name = "", body = ""]) =>
    [
      name,
      lines(body, /^(\w)(\w*),$/g).map(
        ([first = "", rest = ""]) => `"${first.toLowerCase()}${rest}"`,
      ),
    ] as const,
);

const classes = matches(kotlin, /@InvokeArg\nclass (\w+) \{\n(.*?)\n\}/gs).map(
  ([name = "", body = ""]) =>
    [
      name,
      lines(body, /^(?:lateinit )?var (\w+)(?:: ([^=]+?))?(?: = (.+))?$/g).map(
        ([field = "", type = "", start = ""]) =>
          [field, type === "" ? start : type] as const,
      ),
    ] as const,
);

function known(type: string): string {
  if ([...structs, ...enums, ...classes].some(([name]) => name === type)) {
    return type;
  }
  throw new Error(`${type} is not a type that this script can read.`);
}

const rustCommands = matches(
  rust,
  /#\[tauri::command(?:\(async\))?\]\npub (?:async )?fn (\w+)\((.*?)\)(?: -> (.+?))? \{/gs,
).map(([name = "", parameters = "", returned = ""]) => {
  const args = matches(parameters, /(\w+): ([^,]+)/g)
    // What the app itself hands to a command.
    .filter(([, type = ""]) => !type.startsWith("The"))
    .map(([arg = "", type = ""]) => [camelCase(arg), fromRust(type)] as const);
  const [, value = returned] = /^Result<(.+), \w+>$/.exec(returned) ?? [];
  return [name, args.length === 0 ? "null" : record(args), fromRust(value)];
});

const kotlinCommands = plugins.flatMap(({ plugin, source }) =>
  matches(
    source,
    /@Command\n {2}fun (\w+)\(invoke: Invoke\) \{\n(.*?)\n {2}\}/gs,
  ).map(([name = "", body = ""]) => {
    const [, args] = /parseArgs\((\w+)::class/.exec(body) ?? [];
    if (/\bresolve(?:Object)?\((?!\))/.test(body)) {
      throw new Error(`This script cannot read what ${name} returns.`);
    }
    if (args === undefined && /\b(?:parse|get|getRaw)Args\b/.test(body)) {
      throw new Error(`This script cannot read what ${name} takes.`);
    }
    return [
      `"plugin:${plugin}|${name}"`,
      args === undefined ? "null" : known(args),
      "null",
    ];
  }),
);

/** A command that is registered but was not found above would be missing without a word. */
function checkNothingIsMissing(): void {
  const [, registered = ""] =
    /generate_handler!\[(.*?)\]/s.exec(
      readFileSync("src-tauri/src/lib.rs", "utf8"),
    ) ?? [];
  const names = matches(registered, /(\w+)\s*(?:,|$)/g).map(
    ([name = ""]) => name,
  );
  const missing = names.filter(
    (name) => !rustCommands.some(([found]) => found === name),
  );
  const inKotlin = kotlin.match(/@Command\b/g)?.length;
  if (
    names.length === 0 ||
    missing.length > 0 ||
    names.length !== rustCommands.length ||
    inKotlin !== kotlinCommands.length
  ) {
    throw new Error(
      `Not every command could be read. Missing: ${missing.join(", ")}`,
    );
  }
}

checkNothingIsMissing();

const types = await format(
  [
    "// Written by `native/write-commands.ts`, from the Rust and the Kotlin in `src-tauri`.",
    'import type { Channel } from "@tauri-apps/api/core";\n',
    ...structs.map(
      ([name, fields]) =>
        `export interface ${name} ${record(fields.map(([field, type]) => [field, fromRust(type)]))}\n`,
    ),
    ...enums.map(
      ([name, variants]) => `export type ${name} = ${variants.join(" | ")};\n`,
    ),
    ...classes.map(
      ([name, fields]) =>
        `export interface ${name} ${record(fields.map(([field, type]) => [field, fromKotlin(type)]))}\n`,
    ),
    "/** `args` is null for a command that takes nothing. */",
    `export interface Commands ${record(
      [...rustCommands, ...kotlinCommands].map(
        ([name = "", args = "", returns = ""]) => [
          name,
          record([
            ["args", args],
            ["returns", returns],
          ]),
        ],
      ),
    )}`,
  ].join("\n"),
  { parser: "typescript" },
);

if (!process.argv.includes("--check")) {
  writeFileSync(written, types);
} else if (readFileSync(written, "utf8") !== types) {
  throw new Error(
    `${written} is not what the commands say. Run \`pnpm run format\`.`,
  );
}
