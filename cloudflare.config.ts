import { bindings, defineConfig } from "cf/config";
import * as entrypoint from "./server/worker.ts" with { type: "cf-worker" };

export default defineConfig(({ isPreview }) => ({
  worker: {
    name: "coach",
    compatibilityDate: "2026-12-01",
    entrypoint,
    assets: {
      notFoundHandling: "single-page-application",
      runWorkerFirst: ["/v1/*"],
    },
    env: {
      // The code of a branch can write to what it is bound to, so never to the real one.
      LIBRARY: bindings.d1({
        name: isPreview ? "coach-library-previews" : "coach-library",
      }),
    },
    // src/Builds/updates.ts downloads from here. Each preview gets a subdomain.
    domains: [
      { hostname: "coach.jardoole.xyz", production: true, previews: true },
    ],
  },
}));
