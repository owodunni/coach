import { readFileSync } from "node:fs";
import type { Page } from "@playwright/test";

const library: unknown = JSON.parse(
  readFileSync(new URL("../src-tauri/library.json", import.meta.url), "utf8"),
);

// The tests run in a browser, where Tauri's own bridge to Rust is missing.
export async function answerLibrary(page: Page): Promise<void> {
  await page.addInitScript((answer) => {
    Object.assign(window, {
      __TAURI_INTERNALS__: {
        invoke: (command: string) =>
          command === "library"
            ? Promise.resolve(answer)
            : Promise.reject(new Error(`Unknown command: ${command}`)),
      },
    });
  }, library);
}
