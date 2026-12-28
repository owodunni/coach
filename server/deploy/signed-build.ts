import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { zipSync } from "fflate";
import type { Plugin } from "vite";

/**
 * Adds what the app downloads: every file of the site in one signed bundle. The
 * private key comes from TAURI_SIGNING_PRIVATE_KEY and its _PASSWORD.
 */
export function signedBuild(preview: string | null): Plugin {
  return {
    name: "signed-build",
    apply: "build",
    enforce: "post",
    applyToEnvironment: ({ name }) => name === "client",
    generateBundle: {
      order: "post",
      handler(_options, output): void {
        const files = Object.fromEntries(
          Object.values(output).map((file) => {
            const content = file.type === "chunk" ? file.code : file.source;
            return [file.fileName, Buffer.from(content)];
          }),
        );
        const publicKey = `src-tauri/${preview === null ? "releases" : "previews"}.pub`;
        this.emitFile({
          type: "asset",
          fileName: "bundle.signed",
          source: signedZip(files, (zip) => sign(zip, publicKey)),
        });

        // The app reads these from its own address, tauri.localhost.
        this.emitFile({
          type: "asset",
          fileName: "_headers",
          source: ["/build.json", "/bundle.signed"]
            .map((path) => `${path}\n  Access-Control-Allow-Origin: *\n`)
            .join(""),
        });

        if (preview !== null) {
          this.emitFile({
            type: "asset",
            fileName: "open.html",
            source: readFileSync("server/deploy/open.html", "utf8").replaceAll(
              "PREVIEW_NAME",
              preview,
            ),
          });
        }
      },
    },
  };
}

export function signedZip(
  files: Record<string, Uint8Array>,
  sign: (zip: Uint8Array) => string,
): Buffer {
  const zip = zipSync(files);
  return Buffer.concat([Buffer.from(`${sign(zip)}\n`), zip]);
}

function sign(zip: Uint8Array, publicKey: string): string {
  const folder = mkdtempSync(join(tmpdir(), "coach-"));
  try {
    const file = join(folder, "bundle.zip");
    writeFileSync(file, zip);
    execFileSync("node_modules/.bin/tauri", ["signer", "sign", file], {
      stdio: ["ignore", "ignore", "inherit"],
    });
    const signature = readFileSync(`${file}.sig`, "utf8");
    if (!isSignedFor(readFileSync(publicKey, "utf8"), signature)) {
      throw new Error(`The signing key does not belong to ${publicKey}.`);
    }
    return signature;
  } finally {
    rmSync(folder, { recursive: true });
  }
}

/** Without the key for it, every phone would refuse the build, without anyone noticing. */
export function isSignedFor(publicKey: string, signature: string): boolean {
  return keyId(signature).equals(keyId(publicKey));
}

/** Each is a file in base64: a line of comment, then 2 bytes and the key's ID. */
function keyId(file: string): Buffer {
  const [, line = ""] = Buffer.from(file, "base64").toString().split("\n");
  return Buffer.from(line, "base64").subarray(2, 10);
}
