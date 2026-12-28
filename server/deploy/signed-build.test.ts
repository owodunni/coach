import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { unzipSync } from "fflate";
import { isSignedFor, signedZip } from "./signed-build.ts";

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

void test("tells whether the key that signed belongs to the one in the app", () => {
  const folder = mkdtempSync(join(tmpdir(), "coach-"));
  const signer = (...args: string[]): void => {
    execFileSync("node_modules/.bin/tauri", ["signer", ...args], {
      stdio: ["ignore", "ignore", "inherit"],
    });
  };
  const read = (name: string): string =>
    readFileSync(join(folder, name), "utf8");
  try {
    for (const key of ["ours", "another"]) {
      signer("generate", "--ci", "--password=", "-w", join(folder, key));
    }
    writeFileSync(join(folder, "zip"), "zip");
    signer(
      "sign",
      "--password=",
      "-f",
      join(folder, "ours"),
      join(folder, "zip"),
    );

    assert.equal(isSignedFor(read("ours.pub"), read("zip.sig")), true);
    assert.equal(isSignedFor(read("another.pub"), read("zip.sig")), false);
  } finally {
    rmSync(folder, { recursive: true });
  }
});
