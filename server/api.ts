import type { Check } from "./check.ts";
import {
  type Collection,
  collections,
  type Database,
  Ledger,
} from "./ledger.ts";
import { Problem } from "./problem.ts";
import { type Order, publish, type Receipt, reverse } from "./publish.ts";

const longestBody = 64 * 1024;
const publicationsPerPage = 20;

export interface Dependencies {
  readonly db: Database;
  readonly check: Check;
}

/** `docs/server.md` describes the endpoints. */
export async function handle(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  try {
    return await route(
      request,
      new Ledger(dependencies.db),
      dependencies.check,
    );
  } catch (error) {
    if (error instanceof Problem) {
      return error.toResponse();
    }
    throw error;
  }
}

async function route(
  request: Request,
  ledger: Ledger,
  check: Check,
): Promise<Response> {
  const url = new URL(request.url);
  const [version, name, id, part, ...others] = url.pathname.slice(1).split("/");
  if (version !== "v1" || others.length > 0) {
    throw notFound();
  }

  if (name === "library" && id === undefined) {
    allow(request, "GET");
    return library(request, ledger);
  }

  const collection = collections.find((found) => found === name);
  if (collection !== undefined) {
    allow(request, "GET");
    if (id === undefined) {
      return open({ [collection]: (await ledger.library())[collection] });
    }
    if (part === undefined) {
      return open(await newest(ledger, collection, id));
    }
    if (part === "versions") {
      await authenticate(request, ledger);
      await newest(ledger, collection, id);
      return json(200, { versions: await ledger.versions(collection, id) });
    }
  }

  if (name === "publications") {
    if (id === undefined) {
      allow(request, "GET", "POST");
      const publishedBy = await authenticate(request, ledger);
      if (request.method === "GET") {
        return page(ledger, url.searchParams.get("before"));
      }
      const body = await readBody(request);
      const order = await readOrder(request, url, publishedBy, body);
      return receipt(await publish(ledger, check, order, parse(body)));
    }
    if (part === undefined) {
      allow(request, "GET");
      await authenticate(request, ledger);
      const publication = await ledger.publication(id);
      if (publication === null) {
        throw notFound();
      }
      return json(200, publication);
    }
    if (part === "reversals") {
      allow(request, "POST");
      const publishedBy = await authenticate(request, ledger);
      const order = await readOrder(request, url, publishedBy, "");
      return receipt(await reverse(ledger, check, order, id));
    }
  }

  throw notFound();
}

async function library(request: Request, ledger: Ledger): Promise<Response> {
  const publication = await ledger.newestPublication();
  const headers = {
    ETag: `"${String(publication)}"`,
    // Ask every time, but download only what is new.
    "Cache-Control": "public, no-cache",
    "Access-Control-Allow-Origin": "*",
  };
  // Cloudflare marks the tag as weak when it compresses the answer.
  const known = request.headers.get("If-None-Match")?.replace(/^W\//, "");
  if (known === headers.ETag) {
    return new Response(null, { status: 304, headers });
  }
  return json(200, { publication, ...(await ledger.library()) }, headers);
}

async function newest(
  ledger: Ledger,
  collection: Collection,
  id: string,
): Promise<unknown> {
  const [current] = await ledger.versions(collection, id);
  if (current === undefined) {
    throw notFound();
  }
  return current;
}

async function page(ledger: Ledger, before: string | null): Promise<Response> {
  const found = await ledger.publications(publicationsPerPage + 1, before);
  const publications = found.slice(0, publicationsPerPage);
  const last = publications.at(-1);
  return json(200, {
    publications,
    next:
      found.length > publicationsPerPage && last !== undefined
        ? `/v1/publications?before=${last.id}`
        : null,
  });
}

function receipt({ publication, replayed }: Receipt): Response {
  return json(201, publication, {
    Location: `/v1/publications/${publication.id}`,
    ...(replayed && { "Idempotency-Replayed": "true" }),
  });
}

function allow(request: Request, ...methods: readonly string[]): void {
  if (!methods.includes(request.method)) {
    throw new Problem(
      405,
      "method-not-allowed",
      "What is published is never changed or deleted. Post a publication, or a reversal of one.",
      { Allow: methods.join(", ") },
    );
  }
}

async function authenticate(request: Request, ledger: Ledger): Promise<string> {
  const key = /^Bearer (\S+)$/.exec(
    request.headers.get("Authorization") ?? "",
  )?.[1];
  const name =
    key === undefined ? null : await ledger.nameOfKey(await sha256(key));
  if (name === null) {
    throw new Problem(
      401,
      "unauthorized",
      "This needs a key: “Authorization: Bearer …”.",
      { "WWW-Authenticate": "Bearer" },
    );
  }
  return name;
}

async function readOrder(
  request: Request,
  url: URL,
  publishedBy: string,
  body: string,
): Promise<Order> {
  const idempotencyKey = request.headers.get("Idempotency-Key") ?? "";
  if (!/^[\w-]{8,100}$/.test(idempotencyKey)) {
    throw new Problem(
      400,
      "idempotency-key-missing",
      "Send an “Idempotency-Key”, such as a UUID, and the same one when you try again.",
    );
  }
  const fingerprint = await sha256(`${url.pathname}\n${body}`);
  return { publishedBy, idempotencyKey, fingerprint };
}

async function readBody(request: Request): Promise<string> {
  const tooLong = new Problem(413, "too-long", "The most is 64 KiB.");
  if (Number(request.headers.get("Content-Length") ?? 0) > longestBody) {
    throw tooLong;
  }
  const body = await request.text();
  if (new TextEncoder().encode(body).length > longestBody) {
    throw tooLong;
  }
  return body;
}

function parse(body: string): unknown {
  try {
    return JSON.parse(body) as unknown;
  } catch {
    throw new Problem(400, "not-json", "The body is not JSON.");
  }
}

export async function sha256(text: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(text),
  );
  return Array.from(new Uint8Array(digest), (byte) =>
    byte.toString(16).padStart(2, "0"),
  ).join("");
}

function open(body: unknown): Response {
  return json(200, body, { "Access-Control-Allow-Origin": "*" });
}

function json(
  status: number,
  body: unknown,
  headers: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
      ...headers,
    },
  });
}

function notFound(): Problem {
  return new Problem(404, "not-found", "There is nothing at this address.");
}
