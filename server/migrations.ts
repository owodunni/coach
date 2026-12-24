import { globSync, readFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";

interface Migration {
  name: string;
  sql: string;
}

export const migrationsFolder = "server/migrations";

/** In the order that they are applied. */
export function readMigrations(folder: string): Migration[] {
  return globSync(join(folder, "*/migration.sql"))
    .sort()
    .map((file) => ({
      name: basename(dirname(file)),
      sql: readFileSync(file, "utf8"),
    }));
}

/** A trigger has a semicolon of its own, before its END. */
export function statements(sql: string): string[] {
  return sql
    .replaceAll("--> statement-breakpoint", "")
    .replaceAll(/^\s*--.*$/gm, "")
    .split(/;(?=\s*\n(?!END)|\s*$)/)
    .map((statement) => statement.trim())
    .filter((statement) => statement !== "");
}

const additions = [
  /^CREATE (TABLE|INDEX|UNIQUE INDEX|TRIGGER)\b/i,
  /^INSERT INTO\b/i,
  /^ALTER TABLE \S+ ADD\b/i,
];

/** What a migration does besides adding. Dropping a table does not ask the triggers. */
export function changes(sql: string): string[] {
  const withoutTexts = sql.replaceAll(/'(?:[^']|'')*'/g, "''");
  return withoutTexts
    .replaceAll(/--.*$/gm, "")
    .split(/;(?!\s*END\b)/i)
    .map((statement) => statement.trim())
    .filter(
      (statement) =>
        statement !== "" &&
        !additions.some((addition) => addition.test(statement)),
    );
}
