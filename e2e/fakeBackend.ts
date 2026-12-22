import type { Page } from "@playwright/test";

// The tests run in a browser, where Tauri's own bridge to Rust is missing.
export async function answerGreetings(page: Page): Promise<void> {
  await page.addInitScript(() => {
    Object.assign(window, {
      __TAURI_INTERNALS__: {
        invoke: (command: string, { name }: { name: string }) =>
          command === "greet"
            ? Promise.resolve(`Hello, ${name}!`)
            : Promise.reject(new Error(`Unknown command: ${command}`)),
      },
    });
  });
}
