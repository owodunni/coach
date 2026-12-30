import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openFilters } from "./actions.ts";

test.beforeEach(({ page }) =>
  page.route("https://www.youtube-nocookie.com/**", (route) =>
    route.fulfill({
      contentType: "text/html",
      body: '<!doctype html><html lang="en"><title>Player</title><p>Player</p></html>',
    }),
  ),
);

testAccessibility("an exercise", async (page) => {
  await page.goto("/exercises/double-under");
});

test("goes back once from an exercise with a video to another with one", async ({
  page,
}) => {
  const player = page.frameLocator("iframe").getByText("Player");
  await page.goto("/exercises/double-under");
  await expect(player).toBeVisible();
  await page
    .getByRole("link", { name: /^Single-unders/ })
    .first()
    .click();
  await expect(page.getByTitle("Video of Single-unders")).toBeVisible();
  await expect(player).toBeVisible();
  await page.goBack();
  await expect(page.getByTitle("Video of Double-unders")).toBeVisible();
});

test("leads from a muscle in the drawing to its article, without loading the app again", async ({
  page,
}) => {
  await page.goto("/exercises/deadlift");
  let loads = 0;
  page.on("load", () => (loads += 1));
  // The middle of the shape is the gap between its two halves.
  await page
    .locator('[aria-hidden] a[href="/wiki/glutes"] path')
    .click({ position: { x: 14, y: 25 } });
  await expect(
    page.getByRole("heading", { name: "Glutes", exact: true }),
  ).toBeVisible();
  expect(loads).toBe(0);
});

test("an exercise you avoid is not in the workout of the day until you take that back", async ({
  page,
}) => {
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "≤15", exact: true }).click();
  await page.getByRole("button", { name: "Show 1 workout" }).click();
  const quickPair = page.getByRole("heading", { name: "Quick pair", level: 2 });
  await expect(quickPair).toBeVisible();
  await page.goto("/exercises/burpee");
  await page.getByRole("button", { name: "Avoid", exact: true }).click();
  await page.goto("/");
  await expect(page.getByText(/^No workout fits/)).toBeVisible();
  await page.getByRole("button", { name: "Show exercises you avoid" }).click();
  const avoided = page.getByRole("main").getByRole("listitem");
  await expect(avoided).toHaveCount(1);
  await avoided.getByRole("link", { name: /^Burpees/ }).click();
  await page.getByRole("button", { name: "Avoid", exact: true }).click();
  await page
    .getByRole("navigation")
    .getByRole("link", { name: "Today" })
    .click();
  await expect(quickPair).toBeVisible();
});

test("today's workout stays when you star another exercise, and once you did it also when you avoid what it has", async ({
  page,
}) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const main = page.getByRole("main");
  const workout = main.getByRole("heading", { level: 2 }).first();
  const own = (await workout.textContent()) ?? "";
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(workout).not.toHaveText(own);
  const shown = (await workout.textContent()) ?? "";
  const tab = (name: string): Promise<void> =>
    page.getByRole("navigation").getByRole("link", { name }).click();
  const choose = async (exercise: string, choice: string): Promise<void> => {
    await tab("Library");
    await page.getByRole("searchbox").fill(exercise);
    await main.getByRole("link", { name: exercise }).first().click();
    await page.getByRole("button", { name: choice, exact: true }).click();
    await tab("Today");
  };

  await choose("Deadlifts", "Favourite");
  await expect(workout).toHaveText(shown);

  await page.evaluate(() => {
    const [today] = JSON.parse(
      localStorage.getItem("saved-history") ?? "[]",
    ) as [{ recommended: unknown; done: unknown[] }];
    localStorage.setItem(
      "saved-history",
      JSON.stringify([{ ...today, done: [today.recommended] }]),
    );
  });
  await page.reload();
  await choose("Burpees", "Avoid");
  await expect(workout).toHaveText(shown);
  await expect(main.getByRole("link", { name: "Burpees" })).toBeVisible();
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(workout).not.toHaveText(shown);
});
