import { eq } from "drizzle-orm";
import type { Context } from "hono";
import { bearerAuth } from "hono/bearer-auth";
import { defineMiddleware } from "hono/handler";
import { sha256 } from "hono/utils/crypto";
import type { Environment } from "./api.ts";
import { problem } from "./problem.ts";
import { apiKeys } from "./schema.ts";

const wrongKey = {
  message: (c: Context): Response =>
    problem(
      c,
      401,
      "unauthorized",
      "This needs a key: “Authorization: Bearer …”.",
    ),
};

/** Every key may add and change. */
export const mayWrite = bearerAuth<Environment>({
  verifyToken: async (key, c) => {
    const found = await c.env.db
      .select({ mayDelete: apiKeys.mayDelete })
      .from(apiKeys)
      .where(eq(apiKeys.hash, (await sha256(key)) ?? ""))
      .get();
    c.set("mayDelete", found?.mayDelete ?? false);
    return found !== undefined;
  },
  noAuthenticationHeader: wrongKey,
  invalidAuthenticationHeader: wrongKey,
  invalidToken: wrongKey,
});

/** After `mayWrite`, which finds the key. */
export const mayDelete = defineMiddleware<Environment>(async (c, next) => {
  if (!c.var.mayDelete) {
    return problem(
      c,
      403,
      "forbidden",
      "This key can add and change, but not delete.",
    );
  }
  await next();
  return undefined;
});
