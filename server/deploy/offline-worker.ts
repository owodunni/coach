import { hash } from "node:crypto";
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
        const { [fileName]: worker, ...kept } = output;
        if (worker?.type !== "chunk") {
          throw new Error(`The build has no ${fileName}.`);
        }
        const files = Object.fromEntries(
          Object.values(kept).map((file) => {
            const content = file.type === "chunk" ? file.code : file.source;
            return [
              addressOf(file.fileName),
              `sha256-${hash("sha256", content, "base64")}`,
            ];
          }),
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
