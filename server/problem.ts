/** What went wrong, as RFC 9457 describes it. */
export class Problem extends Error {
  readonly status: number;
  readonly type: string;
  readonly detail: string;
  readonly headers: Record<string, string>;

  constructor(
    status: number,
    type: string,
    detail: string,
    headers: Record<string, string> = {},
  ) {
    super(detail);
    this.status = status;
    this.type = type;
    this.detail = detail;
    this.headers = headers;
  }

  toResponse(): Response {
    return new Response(
      JSON.stringify({
        type: `urn:coach:problem:${this.type}`,
        title: this.type.replaceAll("-", " "),
        status: this.status,
        detail: this.detail,
      }),
      {
        status: this.status,
        headers: {
          "Content-Type": "application/problem+json",
          "Cache-Control": "no-store",
          ...this.headers,
        },
      },
    );
  }
}
