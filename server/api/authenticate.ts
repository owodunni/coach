import type { Context } from "hono";
import { bearerAuth } from "hono/bearer-auth";
import type { Environment } from "./environment.ts";
import { problem } from "./problem.ts";

const unauthorized = {
  message: (c: Context): Response =>
    problem(
      c,
      401,
      "unauthorized",
      "This needs a key: “Authorization: Bearer …”.",
    ),
};

export const authenticate = bearerAuth<Environment>({
  verifyToken: async (key, c) => {
    const name = await c.env.authentication.nameOf(key);
    if (name === null) {
      return false;
    }
    c.set("publishedBy", name);
    return true;
  },
  noAuthenticationHeader: unauthorized,
  invalidAuthenticationHeader: unauthorized,
  invalidToken: unauthorized,
});
