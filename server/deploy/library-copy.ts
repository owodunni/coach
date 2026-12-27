import { execFileSync } from "node:child_process";
import { getTableColumns } from "drizzle-orm";
import type { SQLiteColumn } from "drizzle-orm/sqlite-core";
import { blocks, equipment, exercises, workouts } from "../schema.ts";
import { catchUp } from "../../src/Library/changes.ts";
import { cf, type Database } from "./database.ts";
import type { Changes, Library } from "../library/repository.ts";

const tables = { equipment, exercises, blocks, workouts };
type Collection = keyof typeof tables;
type Items = readonly object[];

/** What is on the real server. */
export async function readLibrary(): Promise<Library> {
  const known = await catchUp(null, (query) => {
    const address = `https://coach.jardoole.xyz/v1/changes?${new URLSearchParams(query).toString()}`;
    const page = execFileSync("curl", ["--fail", "--silent", address], {
      encoding: "utf8",
      maxBuffer: 64 * 1024 * 1024,
    });
    return Promise.resolve(JSON.parse(page) as Changes);
  });
  if (known === null) {
    throw new Error("The server sent no library.");
  }
  return known.library;
}

/** Adds what is on the real server, and replaces what has the same id. */
export async function copyLibraryTo(database: Database): Promise<void> {
  const library = await readLibrary();
  for (const collection of Object.keys(tables) as Collection[]) {
    const items = library[collection];
    for (const part of inParts(items)) {
      cf(
        ...["d1", "query", database.uuid],
        ...["--sql", copyInto(collection, items)],
        ...["--params", JSON.stringify(part)],
      );
    }
  }
}

/** Linux allows 128 KiB for one argument of a command, and an item has at most 64. */
export function inParts(items: Items): Items[] {
  const parts: object[][] = [];
  let left = 0;
  for (const item of items) {
    const size = Buffer.byteLength(JSON.stringify(item)) + 2;
    if (size > left) {
      parts.push([]);
      left = 120 * 1024;
    }
    parts.at(-1)?.push(item);
    left -= size;
  }
  return parts;
}

/**
 * Leaves out the columns that only the branch has, so they get their default. What is the same
 * already stays as it is, or every phone with the preview would download it again.
 */
export function copyInto(collection: Collection, items: Items): string {
  const columns = Object.entries<SQLiteColumn>(
    getTableColumns(tables[collection]),
  ).filter(([key]) => key !== "position" && items.some((item) => key in item));
  const names = columns.map(([, { name }]) => `"${name}"`);
  const values = columns.map(([key]) => `value ->> '${key}'`);
  const updates = names.map((name) => `${name} = excluded.${name}`);
  const differences = names.map(
    (name) => `${collection}.${name} IS NOT excluded.${name}`,
  );
  return `INSERT INTO ${collection} (${names.join(", ")}) SELECT ${values.join(", ")} FROM json_each(?) WHERE true ON CONFLICT (id) DO UPDATE SET ${updates.join(", ")} WHERE ${differences.join(" OR ")}`;
}
