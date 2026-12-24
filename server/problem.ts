import type { Context } from "hono";
import { HTTPException } from "hono/http-exception";
import type { ContentfulStatusCode } from "hono/utils/http-status";
import { Refusal } from "./library/logic.ts";

const statuses: Record<Refusal["reason"], ContentfulStatusCode> = {
  "not-found": 404,
  "in-use": 409,
  outdated: 409,
  unreadable: 422,
};

/** What went wrong, as RFC 9457 describes it. */
export function problem(
  c: Context,
  status: ContentfulStatusCode,
  type: string,
  detail: string,
): Response {
  return c.body(
    JSON.stringify({
      type: `urn:coach:problem:${type}`,
      title: type.replaceAll("-", " "),
      status,
      detail,
    }),
    status,
    { "Content-Type": "application/problem+json" },
  );
}

export function problemFrom(error: Error, c: Context): Response {
  if (error instanceof Refusal) {
    return problem(c, statuses[error.reason], error.reason, error.message);
  }
  if (error instanceof HTTPException) {
    // Only what Hono finds wrong with a body comes without a response of ours.
    return error.res === undefined
      ? problem(c, 400, "not-json", error.message)
      : error.getResponse();
  }
  // Cloudflare logs what a Worker throws.
  throw error;
}
