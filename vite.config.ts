import { fileURLToPath } from "node:url";
import tailwindcss from "@tailwindcss/vite";
import { defineConfig } from "vite";
import elm from "vite-plugin-elm";

// Set by `tauri android dev` so that a phone can reach this computer.
const tauriDevHost = process.env["TAURI_DEV_HOST"];

export default defineConfig({
  plugins: [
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
