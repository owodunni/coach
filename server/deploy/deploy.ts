// Deploys the build of main or of a branch, after bringing its database up to date.
// Run by Cloudflare, which does not wait for the checks on GitHub.
import { execFileSync } from "node:child_process";
import { type Database, findDatabase, howToMake } from "./database.ts";
import { previewBeingBuilt } from "./preview-name.ts";

function cf(...parameters: string[]): void {
  execFileSync("cf", parameters, { stdio: "inherit" });
}

function applyMigrations(database: Database): void {
  cf(
    ...["d1", "migrations", "apply", database.uuid],
    ...["--dir", "server/migrations"],
    ...["--pattern", "server/migrations/*/migration.sql"],
  );
  // For cloudflare.config.ts, because a preview does not find its database by name.
  process.env["LIBRARY_DATABASE_ID"] = database.uuid;
}

const preview = previewBeingBuilt();
if (preview === null && process.env["WORKERS_CI_BRANCH"] !== "main") {
  throw new Error("Cloudflare runs this, when it builds a push.");
}
const databaseName =
  preview === null ? "coach-library" : "coach-library-previews";
const database = findDatabase(databaseName);

if (database !== undefined) {
  applyMigrations(database);
} else {
  const missing = howToMake(databaseName);
  if (preview === null) {
    throw new Error(missing);
  }
  process.stderr.write(`${missing} This preview goes out without a library.\n`);
}

if (preview === null) {
  cf("deploy");
} else {
  cf("previews", "deploy", "--preview-name", preview);
}
