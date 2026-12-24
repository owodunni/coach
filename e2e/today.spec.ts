import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openFilters, unfoldEquipment } from "./actions.ts";

test("the filter decides which workout you get", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "10 min", exact: true }).click();
  await page.getByRole("button", { name: "Show 1 workout" }).click();
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(page.getByRole("heading", { name: "Quick pair" })).toBeVisible();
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
  await expect(page.getByText("Any time · ")).toContainText("With a partner");
  expect(await list.count()).toBeLessThan(all);
  await page.getByRole("button", { name: "Show all" }).click();
  await expect(list).toHaveCount(all);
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
  await page.getByRole("button", { name: "Close" }).click({
    position: { x: 10, y: 10 },
  });
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(workout).toHaveText(first);
});

test("remembers your equipment and favourites, which come first", async ({
  page,
}) => {
  await page.goto("/");
  await openFilters(page);
  await unfoldEquipment(page, "Free weights");
  await page.getByRole("checkbox", { name: "Dumbbells" }).click();
  await page.getByRole("button", { name: "Favourite: Kettlebell" }).click();
  await page.goto("/");
  await expect(page.getByRole("button", { name: "Filters, 2" })).toBeVisible();
  await page.getByRole("button", { name: "Compose a new workout" }).click();
  await expect(
    page.getByRole("main").getByRole("link", { name: /Kettlebell|Goblet/ }),
  ).not.toHaveCount(0);

  await openFilters(page);
  await unfoldEquipment(page, "Free weights");
  for (const name of ["Dumbbells", "Kettlebell"])
    await expect(page.getByRole("checkbox", { name })).toBeChecked();
  await expect(
    page.getByRole("button", { name: "Favourite: Kettlebell" }),
  ).toHaveAttribute("aria-pressed", "true");
});

test("leads from an exercise of the workout to how it is done", async ({
  page,
}) => {
  await page.goto("/");
  const exercise = page.getByRole("main").getByRole("listitem").first();
  await exercise.getByRole("link").click();
  await expect(
    page.getByRole("link", { name: "Find videos on YouTube" }),
  ).toBeVisible();
});

/** The times are part of the touches, so that a busy computer does not turn a slow swipe into a fling. */
async function swipeDown(
  page: Page,
  swipe: { readonly distance: number; readonly seconds: number },
): Promise<void> {
  const title = page.getByRole("dialog").getByRole("heading", { level: 2 });
  const { x, y } = (await title.boundingBox()) ?? { x: 0, y: 0 };
  const browser = await page.context().newCDPSession(page);
  const start = Date.now() / 1000;
  const steps = 10;
  for (let step = 0; step <= steps; step += 1) {
    await browser.send("Input.dispatchTouchEvent", {
      type: step === 0 ? "touchStart" : "touchMove",
      touchPoints: [{ x: x + 5, y: y + 5 + (swipe.distance * step) / steps }],
      timestamp: start + (swipe.seconds * step) / steps,
    });
  }
  await browser.send("Input.dispatchTouchEvent", {
    type: "touchEnd",
    touchPoints: [],
    timestamp: start + swipe.seconds,
  });
}

test.describe("a sheet, with a finger", () => {
  test.use({ hasTouch: true });

  test("closes when you swipe it down", async ({ page }) => {
    await page.goto("/timer");
    await page.goto("/");
    await openFilters(page);
    const sheet = page.getByRole("dialog");
    const show = sheet.getByRole("button", { name: /^Show/ });
    await expect(show).toBeInViewport({ ratio: 1 });
    await swipeDown(page, { distance: 300, seconds: 0.2 });
    await expect(sheet).toBeHidden();
    await expect(page).toHaveURL("/");
    await openFilters(page);
    await expect(show).toBeInViewport({ ratio: 1 });
  });

  test("comes back when you hardly move it", async ({ page }) => {
    await page.goto("/");
    await openFilters(page);
    const sheet = page.getByRole("dialog");
    const start = await sheet.boundingBox();
    await sheet.evaluate((element) => {
      element.parentElement?.addEventListener("scroll", () => {
        element.dataset["moved"] = "yes";
      });
    });
    await swipeDown(page, { distance: 60, seconds: 2 });
    await expect(sheet).toHaveAttribute("data-moved", "yes");
    await expect.poll(() => sheet.boundingBox()).toEqual(start);
  });
});

testAccessibility("today", async (page) => {
  await page.goto("/");
});

testAccessibility("choosing a filter", async (page) => {
  await page.goto("/");
  await openFilters(page);
  await unfoldEquipment(page, "Free weights");
  await page.getByRole("checkbox", { name: "Barbell" }).click();
});

testAccessibility("a filter that nothing fits", async (page) => {
  await page.goto("/workouts");
  await page.getByRole("searchbox").fill("xyz");
  await openFilters(page);
  await page.getByRole("button", { name: "No workout fits" }).waitFor();
});
