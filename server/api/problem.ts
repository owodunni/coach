import type { Context } from "hono";
import { HTTPException } from "hono/http-exception";
import type { ContentfulStatusCode } from "hono/utils/http-status";
import { type Reason, Refusal } from "../logic/refusal.ts";

const statuses: Record<Reason, ContentfulStatusCode> = {
  "not-found": 404,
  "already-reversed": 409,
  "version-conflict": 409,
  "invalid-publication": 422,
  "idempotency-key-reused": 422,
  "daily-limit-reached": 429,
};

/** What went wrong, as RFC 9457 describes it. */
export function problem(
  c: Context,
  status: ContentfulStatusCode,
  type: string,
  detail: string,
  headers: Record<string, string> = {},
): Response {
  return c.body(
    JSON.stringify({
      type: `urn:coach:problem:${type}`,
      title: type.replaceAll("-", " "),
      status,
      detail,
    }),
    status,
    { "Content-Type": "application/problem+json", ...headers },
  );
}

export function problemFrom(error: Error, c: Context): Response {
  if (error instanceof Refusal) {
    return problem(
      c,
      statuses[error.reason],
      error.reason,
      error.message,
      error.reason === "daily-limit-reached" ? { "Retry-After": "3600" } : {},
    );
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
