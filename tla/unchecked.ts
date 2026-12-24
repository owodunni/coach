// Finds what a spec defines but no configuration checks: a promise that TLC skips
// without a word, or a step that is missing from Next.
import { globSync, readFileSync } from "node:fs";
import { basename, dirname } from "node:path";

/** The files of one folder, where TLC looks: their names and what is in them. */
export type Files = Readonly<Record<string, string>>;

/** Top-level definitions start a line. Those inside a LET are indented. */
const definition =
  /^(?:LOCAL +)?([A-Za-z_]\w*)(?:\([^)]*\)|\[[^\]]*\])? *==(?!=)/gm;

function withoutComments(text: string): string {
  let withoutBlocks = text.replace(/\\\*.*/g, "");
  for (let before = ""; before !== withoutBlocks;) {
    before = withoutBlocks;
    withoutBlocks = before.replace(/\(\*(?:(?!\(\*|\*\))[^])*\*\)/g, "");
  }
  return withoutBlocks;
}

function wordsIn(text: string): string[] {
  return (
    text
      .replace(/"[^"\n]*"/g, "")
      // Fairness does not make a step happen: only `Next` does.
      .replace(/\b[WS]F_(\w+|<<[^>]*>>)\((?:[^()]|\([^()]*\))*\)/g, " $1 ")
      // `[Next]_vars` uses `vars`.
      .replace(/(?<=[\]>])_/g, " ")
      .match(/[A-Za-z_]\w*/g) ?? []
  );
}

/** Each name a module defines, with the words its definition uses. */
function definitionsIn(module: string): Map<string, string[]> {
  const starts = [...module.matchAll(definition)];
  return new Map(
    starts.map((start, index) => [
      start[1] ?? "",
      wordsIn(
        module.slice(start.index + start[0].length, starts[index + 1]?.index),
      ),
    ]),
  );
}

export function uncheckedDefinitions(files: Files): string[] {
  const modules = new Map(
    Object.entries(files)
      .filter(([file]) => file.endsWith(".tla"))
      .map(([file, text]) => {
        const module = withoutComments(text);
        return [
          file.replace(/\.tla$/, ""),
          { words: wordsIn(module), definitions: definitionsIn(module) },
        ];
      }),
  );
  const checked = new Set<string>();

  /** A module sees its own definitions, and those of the modules it names. */
  function visibleFrom(name: string, seen = new Set<string>()): Set<string> {
    const module = modules.get(name);
    if (module !== undefined && !seen.has(name)) {
      seen.add(name);
      module.words.forEach((word) => visibleFrom(word, seen));
    }
    return seen;
  }

  function check(word: string, visible: ReadonlySet<string>): void {
    for (const name of visible) {
      const uses = modules.get(name)?.definitions.get(word);
      if (uses !== undefined && !checked.has(`${name}.tla: ${word}`)) {
        checked.add(`${name}.tla: ${word}`);
        uses.forEach((used) => {
          check(used, visible);
        });
      }
    }
  }

  for (const [file, text] of Object.entries(files)) {
    if (file.endsWith(".cfg")) {
      const visible = visibleFrom(file.replace(/\..*$/, ""));
      wordsIn(withoutComments(text)).forEach((word) => {
        check(word, visible);
      });
    }
  }
  return [...modules].flatMap(([name, { definitions }]) =>
    [...definitions.keys()]
      .map((word) => `${name}.tla: ${word}`)
      .filter((defined) => !checked.has(defined)),
  );
}

if (import.meta.main) {
  const paths = globSync("{src,src-tauri/src,server}/**/*.{tla,cfg}").sort();
  const unchecked = [...new Set(paths.map(dirname))].flatMap((folder) =>
    uncheckedDefinitions(
      Object.fromEntries(
        paths
          .filter((path) => dirname(path) === folder)
          .map((path) => [basename(path), readFileSync(path, "utf8")]),
      ),
    ).map((definition) => `${folder}/${definition}`),
  );
  if (unchecked.length > 0) {
    process.stderr.write(
      `No configuration checks these. Add a promise to a .cfg, a step to Next, or remove it:\n${unchecked.join("\n")}\n`,
    );
    process.exitCode = 1;
  }
}
