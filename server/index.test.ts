import assert from "node:assert/strict";
import { test } from "node:test";
import worker from "./index.ts";

void test("GET /health answers that the Worker is up", async () => {
  const response = worker.fetch(new Request("https://coach.example/health"));
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: "ok" });
});

void test("any other address is not found", () => {
  const response = worker.fetch(new Request("https://coach.example/"));
  assert.equal(response.status, 404);
});
