import assert from "node:assert/strict";
import { test } from "node:test";
import worker from "./index.ts";

void test("says that it is up", async () => {
  const response = worker.fetch(new Request("https://coach.example/health"));
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: "ok" });
});

void test("knows no other address", () => {
  const response = worker.fetch(new Request("https://coach.example/"));
  assert.equal(response.status, 404);
});
