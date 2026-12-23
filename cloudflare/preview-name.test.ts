import assert from "node:assert/strict";
import { test } from "node:test";
import { previewName } from "./preview-name.ts";

void test("makes a branch part of a hostname", () => {
  assert.equal(previewName("claude/Fix_the--timer"), "claude-fix-the-timer");
  assert.equal(previewName("/odd/"), "odd");
});

void test("shortens a long branch without ending in a dash", () => {
  assert.equal(
    previewName(`${"a".repeat(39)}-${"b".repeat(20)}`),
    "a".repeat(39),
  );
});
