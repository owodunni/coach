// Deploys the build of main or of a branch, after bringing its database up to date.
// Run by Cloudflare, which does not wait for the checks on GitHub.
import { cf, type Database, findDatabase, howToMake } from "./database.ts";
import { copyLibraryTo } from "./library-copy.ts";
import { previewBeingBuilt } from "./preview-name.ts";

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
if (preview !== null && findDatabase(databaseName) === undefined) {
  cf("d1", "create", "--name", databaseName);
}
const database = findDatabase(databaseName);
if (database === undefined) {
  throw new Error(howToMake(databaseName));
}
applyMigrations(database);

if (preview === null) {
  cf("deploy");
} else {
  try {
    await copyLibraryTo(database);
  } catch (error) {
    // Such as a branch that renames a column.
    process.stderr.write(
      `${String(error)}
This preview keeps the library it had.
`,
    );
  }
  cf("previews", "deploy", "--preview-name", preview);
}
