/**
 * Makes a key for publishing: `pnpm run key:new <name>`. The database gets only its
 * hash, so this is the only time that anyone sees the key.
 */
import { createHash, randomBytes } from "node:crypto";

const name = process.argv[2] ?? "";
if (!/^[a-z0-9-]{1,40}$/.test(name)) {
  throw new Error("Name the key after what uses it, such as claude-code.");
}

const key = `coach_${randomBytes(32).toString("base64url")}`;
const hash = createHash("sha256").update(key).digest("hex");
const now = new Date().toISOString();

process.stdout.write(`The key, for whoever publishes:

  ${key}

Let the server accept it, with the ID of the database:

  pnpm exec cf d1 query <database-id> --sql "INSERT INTO keys (name, hash, created_at) VALUES ('${name}', '${hash}', '${now}')"
`);
