import { zValidator } from "@hono/zod-validator";
import { Hono } from "hono";
import { cors } from "hono/cors";
import { etag, RETAINED_304_HEADERS } from "hono/etag";
import { authenticate } from "../keys/authenticate.ts";
import type { Environment } from "../environment.ts";
import { itemAddress, itemsAddress } from "./requests.ts";

const itemsPath = "/:collection{exercises|blocks|workouts}";

/** Everyone can read the library, and only a key its history. */
export const libraryRoutes = new Hono<Environment>()
  .get(
    "/library",
    cors(),
    etag({
      retainedHeaders: [...RETAINED_304_HEADERS, "Access-Control-Allow-Origin"],
    }),
    async (c) => {
      const library = await c.env.library.library();
      return c.json(library, 200, {
        ETag: `"${String(library.publication)}"`,
        // Ask every time, but download only what is new.
        "Cache-Control": "public, no-cache",
      });
    },
  )
  .get(itemsPath, cors(), zValidator("param", itemsAddress), async (c) => {
    const { collection } = c.req.valid("param");
    const library = await c.env.library.library();
    return c.json({ [collection]: library[collection] });
  })
  .get(
    `${itemsPath}/:id`,
    cors(),
    zValidator("param", itemAddress),
    async (c) => {
      const { collection, id } = c.req.valid("param");
      const [newest] = await c.env.library.versions(collection, id);
      return c.json(newest);
    },
  )
  .get(
    `${itemsPath}/:id/versions`,
    authenticate,
    zValidator("param", itemAddress),
    async (c) => {
      const { collection, id } = c.req.valid("param");
      return c.json({
        versions: await c.env.library.versions(collection, id),
      });
    },
  );
