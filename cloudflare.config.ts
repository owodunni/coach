import { defineConfig } from "cf/config";

export default defineConfig({
  worker: {
    name: "coach",
    compatibilityDate: "2026-12-01",
    assets: { notFoundHandling: "single-page-application" },
    // src/Builds/updates.ts downloads from here. Each preview gets a subdomain.
    domains: [
      { hostname: "coach.jardoole.xyz", production: true, previews: true },
    ],
  },
});
