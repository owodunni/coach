// Turns the web build in dist/ into what Cloudflare Pages serves from deploy/:
// the site itself, and the same files as one signed bundle for the app.
// The key comes from TAURI_SIGNING_PRIVATE_KEY and its _PASSWORD.
import { execFileSync } from "node:child_process";
import {
  cpSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs";
import { join } from "node:path";

process.chdir(join(import.meta.dirname, ".."));

const files = Object.fromEntries(
  readdirSync("dist", { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile())
    .map((entry) => join(entry.parentPath, entry.name))
    .map((path) => [path.slice("dist".length), readFileSync(path, "base64")]),
);

rmSync("deploy", { recursive: true, force: true });
cpSync("dist", "deploy", { recursive: true });
cpSync("cloudflare/_headers", "deploy/_headers");

const pullRequest = process.env["PULL_REQUEST"];
if (pullRequest !== undefined) {
  const page = readFileSync("cloudflare/open.html", "utf8");
  writeFileSync(
    "deploy/open.html",
    page.replaceAll("PULL_REQUEST", pullRequest),
  );
}

const payload = JSON.stringify({ files });
const unsigned = "deploy/payload.json";
writeFileSync(unsigned, payload);
execFileSync("tauri", ["signer", "sign", unsigned], {
  stdio: ["ignore", "ignore", "inherit"],
});
const signature = readFileSync(`${unsigned}.sig`, "utf8");
rmSync(unsigned);
rmSync(`${unsigned}.sig`);
writeFileSync("deploy/bundle.json", JSON.stringify({ payload, signature }));
