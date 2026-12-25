import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { cloudflare } from "@cloudflare/vite-plugin";
import tailwindcss from "@tailwindcss/vite";
import { defineConfig, type Plugin } from "vite";
import elm from "vite-plugin-elm";
import {
  branchBeingBuilt,
  previewBeingBuilt,
} from "./server/deploy/preview-name.ts";
import { offlineWorker } from "./server/deploy/offline-worker.ts";
import { signedBuild } from "./server/deploy/signed-build.ts";

// Set by `tauri android dev` so that a phone can reach this computer.
const tauriDevHost = process.env["TAURI_DEV_HOST"];

// Set by `tauri build`, which takes only the web code, from dist/.
const isForApk = process.env["TAURI_ENV_PLATFORM"] !== undefined;

const isOnCloudflare = process.env["WORKERS_CI"] !== undefined;

const preview = previewBeingBuilt();

/** Cloudflare may clone only the newest commit. */
function fetchHistory(): void {
  const git = (...args: string[]): string =>
    execFileSync("git", args, { cwd: import.meta.dirname, encoding: "utf8" });
  if (git("rev-parse", "--is-shallow-repository").trim() === "true") {
    git("fetch", "--unshallow");
  }
}

/** Along main only, because a merge brings commits older than the last APK. */
function lastCommit(path: string): { id: string; time: number } {
  const [id = "", time] = execFileSync(
    "git",
    ["log", "-1", "--first-parent", "--format=%H %ct", "--", path],
    { cwd: import.meta.dirname, encoding: "utf8" },
  ).split(" ");
  return { id, time: Number(time) };
}

function nativeApiVersion(): number {
  const rust = readFileSync(
    new URL("src-tauri/src/builds.rs", import.meta.url),
    "utf8",
  );
  const version = /const NATIVE_API_VERSION: u32 = (\d+);/.exec(rust)?.[1];
  if (version === undefined) {
    throw new Error("src-tauri/src/builds.rs has no NATIVE_API_VERSION.");
  }
  return Number(version);
}

/** Says which build this is, to `src-tauri/src/builds/bundle.rs` and `updates.ts`. */
function buildInfo(): Plugin {
  return {
    name: "build-info",
    apply: "build",
    applyToEnvironment: ({ name }) => name === "client",
    // index.html has to know before it can ask for build.json.
    transformIndexHtml: () =>
      preview === null
        ? []
        : [
            {
              tag: "meta",
              attrs: { name: "preview", content: preview },
              injectTo: "head-prepend",
            },
          ],
    generateBundle(): void {
      const newest = lastCommit(".");
      const newestNative = lastCommit("src-tauri");
      this.emitFile({
        type: "asset",
        fileName: "build.json",
        source: JSON.stringify({
          commit: newest.id,
          builtAt: newest.time,
          nativeCommit: newestNative.id,
          nativeChangedAt: newestNative.time,
          nativeApiVersion: nativeApiVersion(),
          preview,
          branch: branchBeingBuilt(),
        }),
      });
    },
  };
}

if (isOnCloudflare) {
  fetchHistory();
}

export default defineConfig({
  plugins: [
    buildInfo(),
    tailwindcss(),
    elm({
      debug: false,
      optimize: true,
      pathToElm: fileURLToPath(import.meta.resolve("elm/bin/elm")),
    }),
    !isForApk && cloudflare(),
    !isForApk && offlineWorker(),
    isOnCloudflare && signedBuild(preview),
  ],
  // Vite would otherwise clear Rust's errors off the terminal.
  clearScreen: false,
  server: {
    // `devUrl` in src-tauri/tauri.conf.json names this port.
    port: 1420,
    strictPort: true,
    host: tauriDevHost ?? false,
    ...(tauriDevHost !== undefined && {
      ws: { protocol: "ws", host: tauriDevHost, port: 1421 },
    }),
    watch: { ignored: ["**/src-tauri/**"] },
  },
});
