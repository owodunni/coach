import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import tailwindcss from "@tailwindcss/vite";
import { defineConfig, type Plugin } from "vite";
import elm from "vite-plugin-elm";

// Set by `tauri android dev` so that a phone can reach this computer.
const tauriDevHost = process.env["TAURI_DEV_HOST"];

// Set by CI to the number of the pull request it builds.
const pullRequest = process.env["PULL_REQUEST"];

/** Along main only, because a merge brings commits older than the last APK. */
function lastCommitTime(path: string): number {
  const time = execFileSync(
    "git",
    ["log", "-1", "--first-parent", "--format=%ct", "--", path],
    { cwd: import.meta.dirname, encoding: "utf8" },
  );
  return Number(time);
}

/** Says which build this is, to `src-tauri/src/builds/bundle.rs` and `updates.ts`. */
function buildInfo(): Plugin {
  return {
    name: "build-info",
    apply: "build",
    generateBundle(): void {
      const nativeLevel = readFileSync(
        new URL("src-tauri/native-level.txt", import.meta.url),
        "utf8",
      );
      this.emitFile({
        type: "asset",
        fileName: "build.json",
        source: JSON.stringify({
          builtAt: lastCommitTime("."),
          nativeChangedAt: lastCommitTime("src-tauri"),
          nativeLevel: Number(nativeLevel),
          preview: pullRequest === undefined ? null : Number(pullRequest),
        }),
      });
    },
  };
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
