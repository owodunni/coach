import { Hono } from "hono";
import { methodNotAllowed } from "hono/method-not-allowed";
import type { Environment } from "./environment.ts";
import { libraryRoutes } from "./library/routes.ts";
import { problem, problemFrom } from "./problem.ts";
import { publicationRoutes } from "./publications/routes.ts";

const app = new Hono<Environment>();

app.use(async (c, next) => {
  await next();
  if (!c.res.headers.has("Cache-Control")) {
    c.header("Cache-Control", "no-store");
  }
});

app.use(
  methodNotAllowed({
    app,
    onMethodNotAllowed: (c, methods) =>
      problem(
        c,
        405,
        "method-not-allowed",
        "What is published is never changed or deleted. Post a publication, or a reversal of one.",
        { Allow: methods.join(", ") },
      ),
  }),
);

app.notFound((c) =>
  problem(c, 404, "not-found", "There is nothing at this address."),
);
app.onError(problemFrom);

/** `docs/server.md` describes the endpoints. */
export const api = app
  .route("/v1", libraryRoutes)
  .route("/v1", publicationRoutes);

/** For a client in TypeScript: `hc<Api>(address)`. */
export type Api = typeof api;
