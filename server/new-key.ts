/**
 * Makes a key that can add and change, and lets the server accept it:
 * `pnpm run key:new <name>`. With `--may-delete`, it can delete too. With `--previews`, it
 * is for the library of the previews. The database gets only its hash, so this is the only
 * time that anyone sees the key.
 */
import { execFileSync } from "node:child_process";
import { createHash, randomBytes } from "node:crypto";
import { parseArgs } from "node:util";
import { findDatabase, howToMake } from "./deploy/database.ts";

const { positionals, values } = parseArgs({
  allowPositionals: true,
  options: {
    "may-delete": { type: "boolean", default: false },
    previews: { type: "boolean", default: false },
  },
});
const [name = ""] = positionals;
if (!/^[a-z0-9-]{1,40}$/.test(name)) {
  throw new Error("Name the key after what uses it, such as claude-code.");
}

const databaseName = values.previews
  ? "coach-library-previews"
  : "coach-library";
const database = findDatabase(databaseName);
if (database === undefined) {
  throw new Error(howToMake(databaseName));
}

const key = `coach_${randomBytes(32).toString("base64url")}`;
const hash = createHash("sha256").update(key).digest("hex");
const now = new Date().toISOString();
const sql = `INSERT INTO api_keys (name, hash, may_delete, created_at) VALUES ('${name}', '${hash}', ${String(values["may-delete"])}, '${now}')`;

execFileSync("cf", ["d1", "query", database.uuid, "--sql", sql], {
  stdio: ["ignore", "ignore", "inherit"],
});
process.stdout.write(`${key}\n`);
