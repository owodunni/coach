import type { Page } from "@playwright/test";

// Skips ahead without playing every tick in between, which is slow.
export async function skip(page: Page, milliseconds: number): Promise<void> {
  await page.clock.runFor(200);
  await page.clock.fastForward(milliseconds);
  await page.clock.runFor(200);
}
