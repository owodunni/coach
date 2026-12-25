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
    // Someone who has been welcomed. `e2e/welcome.spec.ts` starts without.
    storageState: {
      cookies: [],
      origins: [
        {
          origin: new URL(url).origin,
          localStorage: [
            {
              name: "saved-filter",
              value: JSON.stringify({ filter: null, favourites: [] }),
            },
          ],
        },
      ],
    },
  },
  webServer: {
    command: `vite build && vite preview --host 127.0.0.1 --port ${String(port)} --strictPort`,
    url,
  },
});
