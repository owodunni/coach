import { expect, type Locator, type Page } from "@playwright/test";

export async function openFilters(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Filters" }).click();
}

export async function unfoldGroup(page: Page, group: string): Promise<void> {
  await page.getByRole("button", { name: group }).click();
}

export async function openChanges(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Change", exact: true }).click();
}

export async function startWorkout(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Start workout" }).click();
}

export async function expectNoSidewaysScroll(part: Locator): Promise<void> {
  expect(await part.evaluate((el) => el.scrollWidth <= el.clientWidth)).toBe(
    true,
  );
}

/** The times are part of the touches, so that a busy computer does not turn a slow swipe into a fling. */
export async function swipe(
  page: Page,
  from: Locator,
  {
    distance,
    seconds,
    sideways = false,
  }: {
    readonly distance: number;
    readonly seconds: number;
    readonly sideways?: boolean;
  },
): Promise<void> {
  const { x, y } = (await from.boundingBox()) ?? { x: 0, y: 0 };
  const browser = await page.context().newCDPSession(page);
  const start = Date.now() / 1000;
  const steps = 10;
  for (let step = 0; step <= steps; step += 1) {
    const moved = (distance * step) / steps;
    await browser.send("Input.dispatchTouchEvent", {
      type: step === 0 ? "touchStart" : "touchMove",
      touchPoints: [
        sideways
          ? { x: x + 5 + moved, y: y + 5 }
          : { x: x + 5, y: y + 5 + moved },
      ],
      timestamp: start + (seconds * step) / steps,
    });
  }
  await browser.send("Input.dispatchTouchEvent", {
    type: "touchEnd",
    touchPoints: [],
    timestamp: start + seconds,
  });
}
