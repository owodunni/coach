import { execFileSync } from "node:child_process";
import { getTableColumns } from "drizzle-orm";
import type { SQLiteColumn } from "drizzle-orm/sqlite-core";
import { blocks, equipment, exercises, workouts } from "../schema.ts";
import { cf, type Database } from "./database.ts";

const tables = { equipment, exercises, blocks, workouts };
type Collection = keyof typeof tables;
type Items = readonly object[];

/** Adds what is on the real server, and replaces what has the same id. */
export function copyLibraryTo(database: Database): void {
  const library = JSON.parse(
    execFileSync(
      "curl",
      ["--fail", "--silent", "https://coach.jardoole.xyz/v1/library"],
      { encoding: "utf8" },
    ),
  ) as Record<Collection, Items>;
  for (const collection of Object.keys(tables) as Collection[]) {
    const items = library[collection];
    cf(
      ...["d1", "query", database.uuid],
      ...["--sql", copyInto(collection, items)],
      ...["--params", JSON.stringify(items)],
    );
  }
}

/** Leaves out the columns that only the branch has, so they get their default. */
export function copyInto(collection: Collection, items: Items): string {
  const columns = Object.entries<SQLiteColumn>(
    getTableColumns(tables[collection]),
  ).filter(([key]) => key !== "position" && items.some((item) => key in item));
  const names = columns.map(([, { name }]) => `"${name}"`);
  const values = columns.map(([key]) => `value ->> '${key}'`);
  const updates = names.map((name) => `${name} = excluded.${name}`);
  return `INSERT INTO ${collection} (${names.join(", ")}) SELECT ${values.join(", ")} FROM json_each(?) WHERE true ON CONFLICT (id) DO UPDATE SET ${updates.join(", ")}`;
}
