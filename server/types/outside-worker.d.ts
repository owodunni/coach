import type * as Workers from "@cloudflare/workers-types";

// `cf workers types` declares these for the Worker. The tests and the web app see the
// Worker's code too, and must not get the rest of what it declares.
declare global {
  type D1Database = Workers.D1Database;
  type D1DatabaseSession = Workers.D1DatabaseSession;
  type D1PreparedStatement = Workers.D1PreparedStatement;
  type D1Response = Workers.D1Response;
  type D1Result<T = unknown> = Workers.D1Result<T>;
}
