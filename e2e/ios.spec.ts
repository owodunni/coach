import { devices, expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openFilters, startWorkout } from "./actions.ts";

const { userAgent, viewport } = devices["iPhone 15"];

test.use({ userAgent, viewport });

async function topOfBar(page: Page): Promise<number> {
  const bar = await page.locator("#bar > :visible").first().boundingBox();
  return bar?.y ?? 0;
}

testAccessibility("the list of workouts on iOS", async (page) => {
  await page.goto("/workouts");
});

test("the end of a screen stays clear of the tabs that float over it", async ({
  page,
}) => {
  await page.goto("/workouts");
  const last = page.getByRole("main").getByRole("listitem").last();
  await expect(page.getByRole("navigation")).toBeVisible();
  const screen = await page.locator("#screen").boundingBox();
  expect(screen?.height).toBe(viewport.height);
  await page.locator("#screen").evaluate((screen) => {
    screen.scrollTo(0, screen.scrollHeight);
  });
  await expect
    .poll(async () => {
      const row = await last.boundingBox();
      return (row?.y ?? Infinity) + (row?.height ?? 0);
    })
    .toBeLessThan(await topOfBar(page));
});

// Safari would scroll along with it.
test("the sheet does not move in what scrolls around it while it comes up", async ({
  page,
}) => {
  await page.goto("/");
  await page.addStyleTag({
    content:
      ":root { --sheet-entrance: sheet-comes-up 1s -0.5s paused !important }",
  });
  await openFilters(page);
  const sheet = page.getByRole("dialog");
  await expect(sheet).not.toBeInViewport({ ratio: 1 });
  const below = await sheet.evaluate(
    (element) =>
      element.getBoundingClientRect().bottom -
      (element.parentElement?.getBoundingClientRect().bottom ?? 0),
  );
  expect(below).toBeCloseTo(0, 0);
});

test("an icon of iOS takes the place of ours", async ({ page }) => {
  await page.goto("/timer");
  const stopwatch = page.locator("[data-icon=stopwatch]");
  await expect(stopwatch).toHaveCSS("mask-image", /^url/);
  await expect(stopwatch.locator("circle")).toBeHidden();
});

test("the button at the bottom makes room when the clock joins the tabs", async ({
  page,
}) => {
  await page.goto("/workouts/cindy");
  const start = page.getByRole("button", { name: "Start workout" });
  const { y: before } = (await start.boundingBox()) ?? { y: 0 };
  await startWorkout(page);
  await page.getByRole("button", { name: "Back" }).click();
  await expect(page.getByRole("region", { name: "Clock" })).toBeVisible();
  await expect
    .poll(async () => (await start.boundingBox())?.y)
    .toBeLessThan(before);
  const button = await start.boundingBox();
  expect((button?.y ?? Infinity) + (button?.height ?? 0)).toBeLessThan(
    await topOfBar(page),
  );
});

const macSafari = devices["Desktop Safari"].userAgent;
for (const { device, agent, touches, platform } of [
  { device: "an iPhone", agent: userAgent, touches: 5, platform: "ios" },
  { device: "an iPad", agent: macSafari, touches: 5, platform: "ios" },
  { device: "a Mac", agent: macSafari, touches: 0, platform: undefined },
]) {
  test.describe(device, () => {
    test.use({ userAgent: agent });

    test(`${device} gets the look it should`, async ({ page }) => {
      await page.addInitScript((points) => {
        Object.defineProperty(navigator, "maxTouchPoints", {
          get: () => points,
        });
      }, touches);
      await page.goto("/timer");
      await expect(page.getByRole("navigation")).toBeVisible();
      expect(
        await page.evaluate(() => document.documentElement.dataset["platform"]),
      ).toBe(platform);
    });
  });
}

test.describe("an iPad", () => {
  test.use({ viewport: { width: 1194, height: 834 } });

  testAccessibility("the side panel on an iPad", async (page) => {
    await page.goto("/workouts");
    await page.getByRole("link", { name: "Cindy" }).click();
    await page.getByRole("complementary").waitFor();
  });

  test("the side panel makes room for the clock", async ({ page }) => {
    await page.goto("/workouts/cindy");
    await startWorkout(page);
    await page.getByRole("button", { name: "Back" }).click();
    await page
      .getByRole("main")
      .getByRole("link", { name: "Pull-ups" })
      .click();
    const panel = page.getByRole("complementary", { name: "Side panel" });
    await expect
      .poll(async () => {
        const box = await panel.boundingBox();
        return (box?.y ?? Infinity) + (box?.height ?? 0);
      })
      .toBeLessThanOrEqual(await topOfBar(page));
  });
});
