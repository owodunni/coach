import { zValidator } from "@hono/zod-validator";
import { Hono } from "hono";
import { bodyLimit } from "hono/body-limit";
import { authenticate } from "../keys/authenticate.ts";
import type { Environment } from "../environment.ts";
import { problem } from "../problem.ts";
import { idempotencyHeader, newPublication, pageQuery } from "./requests.ts";

const withIdempotencyKey = zValidator(
  "header",
  idempotencyHeader,
  (result, c) =>
    result.success
      ? undefined
      : problem(
          c,
          400,
          "idempotency-key-missing",
          "Send an “Idempotency-Key”, such as a UUID, and the same one when you try again.",
        ),
);

/** The ledger. There is no route that changes or deletes what is in it. */
export const publicationRoutes = new Hono<Environment>()
  .use("/publications/*", authenticate)
  .get("/publications", zValidator("query", pageQuery), async (c) => {
    const { before } = c.req.valid("query");
    const page = await c.env.publications.page(before ?? null);
    return c.json({
      publications: page.publications,
      next:
        page.nextBefore === null
          ? null
          : `/v1/publications?before=${page.nextBefore}`,
    });
  })
  .post(
    "/publications",
    bodyLimit({
      maxSize: 64 * 1024,
      onError: (c) => problem(c, 413, "too-long", "The most is 64 KiB."),
    }),
    withIdempotencyKey,
    zValidator("json", newPublication, (result, c) => {
      if (result.success) {
        return undefined;
      }
      // Hono does not read a body that does not say it is JSON.
      if (c.req.header("Content-Type")?.includes("json") !== true) {
        return problem(
          c,
          415,
          "not-json",
          "Send JSON, with “Content-Type: application/json”.",
        );
      }
      return problem(
        c,
        422,
        "invalid-publication",
        result.error.issues
          .map(({ path, message }) => [...path, message].join(": "))
          .join("\n"),
      );
    }),
    async (c) => {
      const { publication, replayed } = await c.env.publications.publish(
        {
          publishedBy: c.var.publishedBy,
          idempotencyKey: c.req.valid("header")["idempotency-key"],
        },
        c.req.valid("json"),
      );
      return c.json(publication, 201, {
        Location: `/v1/publications/${publication.id}`,
        ...(replayed && { "Idempotency-Replayed": "true" }),
      });
    },
  )
  .get("/publications/:id", async (c) =>
    c.json(await c.env.publications.find(c.req.param("id"))),
  )
  .post("/publications/:id/reversals", withIdempotencyKey, async (c) => {
    const { publication, replayed } = await c.env.publications.reverse(
      {
        publishedBy: c.var.publishedBy,
        idempotencyKey: c.req.valid("header")["idempotency-key"],
      },
      c.req.param("id"),
    );
    return c.json(publication, 201, {
      Location: `/v1/publications/${publication.id}`,
      ...(replayed && { "Idempotency-Replayed": "true" }),
    });
  });
