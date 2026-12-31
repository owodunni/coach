import { defineConfig, devices } from "@playwright/test";

const port = 4183;
const url = `http://127.0.0.1:${String(port)}/`;

export default defineConfig({
  testDir: "e2e",
  forbidOnly: true,
  fullyParallel: true,
  retries: 0,
  reporter: process.env["CI"] === undefined ? "list" : [["list"], ["github"]],
  use: {
    ...devices["Pixel 7"],
    baseURL: url,
    trace: "off",
    // Someone who opened the app before. introduction.spec.ts has a first launch.
    storageState: {
      cookies: [],
      origins: [
        {
          origin: new URL(url).origin,
          localStorage: [{ name: "saved-explained", value: "[]" }],
        },
      ],
    },
    // Nothing answers there, so no test depends on YouTube or the network.
    proxy: { server: "http://127.0.0.1:1", bypass: "127.0.0.1" },
    // It would answer before the tests can. offline.spec.ts allows it.
    serviceWorkers: "block",
  },
  webServer: {
    command: `vite build && vite preview --host 127.0.0.1 --port ${String(port)} --strictPort`,
    url,
  },
});
