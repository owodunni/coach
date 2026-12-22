import { defineConfig, devices } from "@playwright/test";

const port = 4173;
const url = `http://127.0.0.1:${String(port)}/`;

export default defineConfig({
  testDir: "e2e",
  forbidOnly: true,
  retries: 0,
  reporter: process.env["CI"] === undefined ? "list" : [["list"], ["github"]],
  use: { baseURL: url, trace: "off" },
  webServer: {
    command: `vite build && vite preview --host 127.0.0.1 --port ${String(port)} --strictPort`,
    url,
  },
  projects: [
    { name: "phone", use: { ...devices["Pixel 7"] } },
    { name: "desktop", use: { ...devices["Desktop Chrome"] } },
  ],
});
