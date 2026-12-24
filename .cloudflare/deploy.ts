// Deploys the build of main or of a branch, after bringing its database up to date.
// Run by Cloudflare, which does not wait for the checks on GitHub.
import { execFileSync } from "node:child_process";
import {
  changes,
  migrationsFolder,
  readMigrations,
} from "../server/migrations.ts";
import { previewBeingBuilt } from "./preview-name.ts";

interface Database {
  uuid: string;
  name: string;
}

function cf(...parameters: string[]): void {
  execFileSync("cf", parameters, { stdio: "inherit" });
}

function findDatabase(name: string): Database | undefined {
  const found = JSON.parse(
    execFileSync("cf", ["d1", "list", "--name", name, "--per-page", "100"], {
      encoding: "utf8",
      stdio: ["ignore", "pipe", "inherit"],
    }),
  ) as Database[];
  return found.find((database) => database.name === name);
}

function refuseChanges(): void {
  for (const { name, sql } of readMigrations(migrationsFolder)) {
    const refused = changes(sql);
    if (refused.length > 0) {
      throw new Error(`${name} does more than add:\n${refused.join("\n")}`);
    }
  }
}

function applyMigrations(database: Database): void {
  refuseChanges();
  cf(
    ...["d1", "migrations", "apply", database.uuid],
    ...["--dir", migrationsFolder],
    ...["--pattern", `${migrationsFolder}/*/migration.sql`],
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
  const missing = `There is no database. Make it with \`pnpm exec cf d1 create --name ${databaseName}\`.`;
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
