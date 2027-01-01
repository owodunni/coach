import { expect, test, type Locator, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import {
  openFilters,
  skipExplanations,
  startWorkout,
  unfoldGroup,
} from "./actions.ts";
import { skip } from "./clockTime.ts";

test("the filter decides which workout you get", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "≤15", exact: true }).click();
  await page.getByRole("button", { name: "Show 1 workout" }).click();
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(
    page.getByRole("heading", { name: "Quick pair", level: 2 }),
  ).toBeVisible();
  await expect(
    page.getByRole("button", { name: "Another workout" }),
  ).toBeHidden();
});

test("the filter also holds for the list of workouts, until you clear it", async ({
  page,
}) => {
  await page.goto("/workouts");
  const list = page.getByRole("main").getByRole("listitem");
  const all = await list.count();
  await page
    .getByRole("navigation")
    .getByRole("link", { name: "Today" })
    .click();
  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: /^Show/ }).click();
  await page
    .getByRole("navigation")
    .getByRole("link", { name: "Workouts" })
    .click();
  await expect(page.getByText("No equipment · ")).toContainText(
    "With a partner",
  );
  expect(await list.count()).toBeLessThan(all);
  await page.getByRole("button", { name: "Show all" }).click();
  await expect(list).toHaveCount(all);
});

test("what fits only with a substitute is in the list with it, and one tap takes it back", async ({
  page,
}) => {
  await page.goto("/workouts");
  await openFilters(page);
  await page.getByRole("button", { name: "Just me" }).click();
  await page.getByRole("button", { name: /^Show \d/ }).click();
  await page.getByRole("searchbox").fill("annie");
  await page.getByRole("link", { name: "Annie with jumping jacks" }).click();
  await expect(
    page.getByText("Annie with the equipment you have"),
  ).toBeVisible();
  await expect(page.getByText("instead of Double-unders")).toBeVisible();
  await page
    .getByRole("button", { name: "Do Double-unders as prescribed" })
    .click();
  await expect(page).toHaveURL(/\/workouts\/annie$/);
  await expect(page.getByText("Rx as prescribed")).toBeVisible();
});

test("gives another workout, and starts over when the filter changes", async ({
  page,
}) => {
  await page.goto("/");
  const workout = page.getByRole("main").getByRole("heading", { level: 2 });
  const first = (await workout.textContent()) ?? "";
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(workout).not.toHaveText(first);
  await openFilters(page);
  await page.getByRole("button", { name: "Just me" }).click();
  // Not a click on the button beside the sheet: Playwright first scrolls to it, which swipes the sheet away.
  await page.mouse.click(10, 10);
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(workout).toHaveText(first);
});

test("remembers your equipment and favourites, which come first", async ({
  page,
}) => {
  await skipExplanations(page);
  await page.goto("/");
  await openFilters(page);
  await unfoldGroup(page, "Free weights");
  await page.getByRole("checkbox", { name: "Dumbbells" }).click();
  await page
    .getByRole("button", { name: "Favourite: Kettlebell", exact: true })
    .click();
  await page.goto("/");
  await expect(page.getByRole("button", { name: "Filters" })).toBeVisible();
  await openFilters(page);
  await unfoldGroup(page, "Free weights");
  for (const name of ["Dumbbells", "Kettlebell"])
    await expect(page.getByRole("checkbox", { name })).toBeChecked();
  await expect(
    page.getByRole("button", { name: "Favourite: Kettlebell", exact: true }),
  ).toHaveAttribute("aria-pressed", "true");
});

test("undoing that you no longer avoid something gives today's workout back, also in what is saved", async ({
  page,
}) => {
  await skipExplanations(page);
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.addInitScript(() => {
    localStorage.setItem(
      "saved-filter",
      JSON.stringify({
        filter: {
          equipment: ["dumbbell", "kettlebell", "pull-up-bar", "jump-rope"],
          company: "solo",
        },
        favourites: [],
      }),
    );
  });
  await page.goto("/exercises/double-under");
  const avoid = page.getByRole("button", { name: "Avoid: Double-unders" });
  await avoid.click();
  const tab = (name: string): Promise<void> =>
    page.getByRole("navigation").getByRole("link", { name }).click();
  await tab("Today");
  const workout = page
    .getByRole("main")
    .getByRole("heading", { level: 2 })
    .first();
  await expect(async () => {
    await page.getByRole("button", { name: "Another workout" }).click();
    await expect(workout).toHaveText("Bar and rope with single-unders", {
      timeout: 100,
    });
  }).toPass();

  await tab("Exercises");
  await page.getByRole("button", { name: "Avoided", exact: true }).click();
  await expect(page.getByRole("main").getByRole("listitem")).toHaveCount(1);
  await avoid.click();
  await expect(avoid).toBeHidden();
  await page.getByRole("button", { name: "Undo" }).click();
  await expect(avoid).toBeVisible();
  await tab("Today");
  await expect(workout).toHaveText("Bar and rope with single-unders");
  const saved = await page.evaluate(() =>
    localStorage.getItem("saved-history"),
  );
  expect(saved).toContain('"name":"Bar and rope with single-unders"');
});

/** The times are part of the touches, so that a busy computer does not turn a slow swipe into a fling. */
async function swipe(
  page: Page,
  from: Locator,
  {
    distance,
    seconds,
  }: { readonly distance: number; readonly seconds: number },
): Promise<void> {
  const { x, y } = (await from.boundingBox()) ?? { x: 0, y: 0 };
  const browser = await page.context().newCDPSession(page);
  const start = Date.now() / 1000;
  const steps = 10;
  for (let step = 0; step <= steps; step += 1) {
    await browser.send("Input.dispatchTouchEvent", {
      type: step === 0 ? "touchStart" : "touchMove",
      touchPoints: [{ x: x + 5, y: y + 5 + (distance * step) / steps }],
      timestamp: start + (seconds * step) / steps,
    });
  }
  await browser.send("Input.dispatchTouchEvent", {
    type: "touchEnd",
    touchPoints: [],
    timestamp: start + seconds,
  });
}

function titleOf(sheet: Locator): Locator {
  return sheet.getByRole("heading", { level: 2 });
}

test("closes when you swipe it down", async ({ page }) => {
  await page.goto("/timer");
  await page.goto("/");
  await openFilters(page);
  const sheet = page.getByRole("dialog");
  const show = sheet.getByRole("button", { name: /^Show/ });
  await expect(show).toBeInViewport({ ratio: 1 });
  await swipe(page, titleOf(sheet), { distance: 300, seconds: 0.2 });
  await expect(sheet).toBeHidden();
  await expect(page).toHaveURL("/");
  await openFilters(page);
  await expect(show).toBeInViewport({ ratio: 1 });
});

test("the filter stays when you swipe away what explains a star in it", async ({
  page,
}) => {
  await page.goto("/");
  await openFilters(page);
  const filterUrl = page.url();
  await unfoldGroup(page, "Free weights");
  await page.getByRole("button", { name: "Favourite: Kettlebell" }).click();
  const explanation = page.getByRole("dialog", { name: "Star equipment" });
  await page.getByRole("button", { name: "Got it" }).click({ trial: true });
  await swipe(page, titleOf(explanation), { distance: 200, seconds: 0.2 });
  await expect(explanation).toBeHidden();
  await expect(page.getByRole("dialog", { name: "Filters" })).toBeVisible();
  await expect(page).toHaveURL(filterUrl);
});

test("comes back when you swipe fast but not far", async ({ page }) => {
  await page.goto("/");
  await openFilters(page);
  const sheet = page.getByRole("dialog");
  const start = await sheet.boundingBox();
  await sheet.evaluate((element) => {
    element.parentElement?.addEventListener("scroll", () => {
      element.dataset["moved"] = "yes";
    });
  });
  await swipe(page, titleOf(sheet), { distance: 60, seconds: 0.1 });
  await expect(sheet).toHaveAttribute("data-moved", "yes");
  await expect.poll(() => sheet.boundingBox()).toEqual(start);
});

test("scrolls long content between its title and its button", async ({
  page,
}) => {
  await page.setViewportSize({ width: 412, height: 360 });
  await page.goto("/");
  await openFilters(page);
  const sheet = page.getByRole("dialog");
  const time = sheet.getByRole("button", { name: "≤15", exact: true });
  const last = sheet.getByRole("button", { name: "Sandbags and odd objects" });
  const show = sheet.getByRole("button", { name: /^Show/ });
  await expect(time).toBeInViewport({ ratio: 1 });
  await expect(last).not.toBeInViewport();
  await expect(show).toBeInViewport({ ratio: 1 });

  await last.scrollIntoViewIfNeeded();
  await expect(last).toBeInViewport({ ratio: 1 });
  await expect(time).not.toBeInViewport();
  await expect(titleOf(sheet)).toBeInViewport({ ratio: 1 });
  await expect(show).toBeInViewport({ ratio: 1 });
});

test("closes when you swipe down on long content that is at its top, not when you scroll back to it", async ({
  page,
}) => {
  await page.setViewportSize({ width: 412, height: 360 });
  await page.goto("/");
  await openFilters(page);
  const sheet = page.getByRole("dialog");
  const time = sheet.getByRole("button", { name: "≤15", exact: true });
  await expect(time).toBeInViewport({ ratio: 1 });
  // The font changes the size of what is measured.
  await page.evaluate(async () => {
    await document.fonts.ready;
  });
  const atTop = await time.boundingBox();
  const start = await sheet.boundingBox();

  await swipe(page, time, { distance: -60, seconds: 2 });
  await expect.poll(() => time.boundingBox()).not.toEqual(atTop);
  await swipe(page, time, { distance: 220, seconds: 0.2 });
  await expect.poll(() => time.boundingBox()).toEqual(atTop);
  // Gives a sheet that was wrongly closing the time to go.
  await swipe(page, titleOf(sheet), { distance: 20, seconds: 2 });
  await expect.poll(() => sheet.boundingBox()).toEqual(start);

  await swipe(page, time, { distance: 220, seconds: 0.2 });
  await expect(sheet).toBeHidden();
});

test("keeps the workouts of the days before, and highlights those you did", async ({
  page,
}) => {
  await page.clock.install({ time: new Date("2026-01-01T12:00:00") });
  await page.goto("/");
  const workout = page.getByRole("main").getByRole("heading", { level: 2 });
  const skipped = (await workout.textContent()) ?? "";
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(workout).not.toHaveText(skipped);
  const first = (await workout.textContent()) ?? "";
  await page.clock.setSystemTime(new Date("2026-01-02T12:00:00"));
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 1_300_000);
  await page.getByRole("button", { name: "Done" }).click();
  await page.clock.setSystemTime(new Date("2026-01-03T12:00:00"));
  await page.goto("/");

  const days = page.locator("main section");
  const yesterday = days.filter({ hasText: "Yesterday" });
  const before = days.filter({ hasText: "Thursday 1 January" });
  await expect(
    yesterday.getByRole("link", { name: /Cindy.*Done/ }),
  ).toBeVisible();
  await expect(before.getByRole("link", { name: first })).toBeVisible();
  await expect(before).not.toContainText("Done");

  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: /^Show/ }).click();
  await expect(before.getByRole("link", { name: first })).toBeVisible();
});

test("a composed workout is still there the day after, also after a reload", async ({
  page,
}) => {
  await skipExplanations(page);
  await page.clock.install({ time: new Date("2026-01-01T12:00:00") });
  await page.goto("/");
  const workout = page.getByRole("main").getByRole("heading", { level: 2 });
  await expect(async () => {
    await page.getByRole("button", { name: "Another workout" }).click();
    await expect(workout).toHaveText("Slow push-ups and Out and back", {
      timeout: 100,
    });
  }).toPass();

  await page.clock.setSystemTime(new Date("2026-01-02T12:00:00"));
  await page.goto("/");
  await page.getByRole("link", { name: /^Slow push-ups and Out/ }).click();
  await page.reload();
  await expect(
    page.getByRole("heading", { name: "Slow push-ups and Out and back" }),
  ).toBeVisible();

  const star = page.getByRole("button", {
    name: "Favourite: Slow push-ups and Out and back",
  });
  await star.click();
  await expect(star).toHaveAttribute("aria-pressed", "true");
  // Elm's ports wait for a timer, and the test's clock can fire it after the star is drawn.
  await expect
    .poll(() => page.evaluate(() => localStorage.getItem("saved-preferences")))
    .not.toBeNull();
  await page.goto("/workouts");
  await star.last().click();
  await expect(star).toHaveCount(0);
  await page.getByRole("button", { name: "Undo" }).click();
  await expect(star).toHaveCount(2);
});

testAccessibility("today", async (page) => {
  await page.addInitScript(() => {
    localStorage.setItem(
      "saved-history",
      JSON.stringify([
        {
          date: "2025-12-31",
          recommended: { id: "gone", name: "Gone" },
          done: [{ id: "cindy", name: "Cindy" }],
        },
      ]),
    );
  });
  await page.goto("/");
});

testAccessibility("choosing a filter", async (page) => {
  await page.goto("/");
  await openFilters(page);
  await unfoldGroup(page, "Free weights");
  await page.getByRole("checkbox", { name: "Barbell" }).click();
});
