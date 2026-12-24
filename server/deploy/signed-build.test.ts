import assert from "node:assert/strict";
import { test } from "node:test";
import { unzipSync } from "fflate";
import { signedZip } from "./signed-build.ts";

void test("puts the signature of the zip on a line before it", () => {
  const files = {
    "index.html": new Uint8Array(Buffer.from("<!doctype html>")),
    "assets/font.woff2": new Uint8Array([0, 10, 128, 255]),
  };
  let signed = Buffer.alloc(0);
  const bundle = signedZip(files, (zip) => {
    signed = Buffer.from(zip);
    return "signature";
  });

  const end = bundle.indexOf("\n");
  assert.equal(bundle.subarray(0, end).toString(), "signature");
  assert.deepEqual(bundle.subarray(end + 1), signed);
  assert.deepEqual({ ...unzipSync(signed) }, files);
});
