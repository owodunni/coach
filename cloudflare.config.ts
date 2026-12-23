import { defineConfig } from "cf/config";

export default defineConfig({
  worker: {
    name: "coach",
    compatibilityDate: "2026-12-01",
    entrypoint: "./server/index.ts",
    assets: {
      notFoundHandling: "single-page-application",
      runWorkerFirst: ["/health"],
    },
    // src/Builds/updates.ts downloads from here. Each preview gets a subdomain.
    domains: [
      { hostname: "coach.jardoole.xyz", production: true, previews: true },
    ],
  },
});
