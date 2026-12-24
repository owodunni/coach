import type { Services } from "../services.ts";

/** What Hono gives every route, as `c.env` and `c.var`. */
export interface Environment {
  Bindings: Services;
  Variables: {
    /** The name of the key, on the routes that need one. */
    publishedBy: string;
  };
}
