import type { DrizzleD1Database } from "drizzle-orm/d1";
import { Hono } from "hono";
import { type Check, LibraryLogic } from "./library/logic.ts";
import { LibraryRepository } from "./library/repository.ts";
import { libraryRoutes } from "./library/routes.ts";
import { problem, problemFrom } from "./problem.ts";

/** What Hono gives every route, as `c.env` and `c.var`. */
export interface Environment {
  Bindings: { db: DrizzleD1Database; check: Check };
  Variables: { library: LibraryLogic; mayDelete: boolean };
}

/** `docs/server.md` describes the endpoints. */
export const api = new Hono<Environment>()
  .notFound((c) =>
    problem(c, 404, "not-found", "There is nothing at this address."),
  )
  .onError(problemFrom)
  .use(async (c, next) => {
    const repository = new LibraryRepository(c.env.db);
    c.set("library", new LibraryLogic(repository, c.env.check));
    await next();
  })
  .route("/v1", libraryRoutes);

/** For a client in TypeScript: `hc<Api>(address)`. */
export type Api = typeof api;
