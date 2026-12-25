import { createHash } from "node:crypto";
import type { Plugin } from "vite";

const fileName = "offline-worker.js";

/** Builds `src/Builds/offline/worker.ts`, and tells it which files to keep. */
export function offlineWorker(): Plugin {
  return {
    name: "offline-worker",
    apply: "build",
    enforce: "post",
    applyToEnvironment: ({ name }) => name === "client",
    buildStart(): void {
      this.emitFile({
        type: "chunk",
        id: "src/Builds/offline/worker.ts",
        fileName,
      });
    },
    generateBundle: {
      order: "post",
      handler(_options, output): void {
        const worker = output[fileName];
        if (worker?.type !== "chunk") {
          throw new Error(`The build has no ${fileName}.`);
        }
        const files = Object.fromEntries(
          Object.values(output)
            .filter((file) => file !== worker)
            .map((file) => [
              addressOf(file.fileName),
              integrityOf(file.type === "chunk" ? file.code : file.source),
            ]),
        );
        const build = JSON.stringify({ number: Date.now(), files });
        worker.code = `const build = ${build};\n${worker.code}`;
      },
    },
  };
}

/** Cloudflare redirects from index.html, and a page may not start from a redirect. */
function addressOf(file: string): string {
  return file === "index.html" ? "/" : `/${file}`;
}

function integrityOf(content: string | Uint8Array): string {
  return `sha256-${createHash("sha256").update(content).digest("base64")}`;
}
