/**
 * Makes a key that can add and change: `pnpm run key:new <name>`. With `--may-delete`,
 * it can delete too. The database gets only its hash, so this is the only time that
 * anyone sees the key.
 */
import { createHash, randomBytes } from "node:crypto";
import { parseArgs } from "node:util";

const { positionals, values } = parseArgs({
  allowPositionals: true,
  options: { "may-delete": { type: "boolean", default: false } },
});
const [name = ""] = positionals;
if (!/^[a-z0-9-]{1,40}$/.test(name)) {
  throw new Error("Name the key after what uses it, such as claude-code.");
}

const key = `coach_${randomBytes(32).toString("base64url")}`;
const hash = createHash("sha256").update(key).digest("hex");
const now = new Date().toISOString();

process.stdout.write(`The key, for whoever uses it:

  ${key}

Let the server accept it, with the ID of the database:

  pnpm exec cf d1 query <database-id> --sql "INSERT INTO api_keys (name, hash, may_delete, created_at) VALUES ('${name}', '${hash}', ${String(values["may-delete"])}, '${now}')"
`);
