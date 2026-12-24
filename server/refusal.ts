export type Reason =
  | "not-found"
  | "already-reversed"
  | "version-conflict"
  | "invalid-publication"
  | "idempotency-key-reused"
  | "daily-limit-reached";

/** Why the server does not do what someone asked. */
export class Refusal extends Error {
  readonly reason: Reason;

  constructor(reason: Reason, detail: string) {
    super(detail);
    this.reason = reason;
  }
}
