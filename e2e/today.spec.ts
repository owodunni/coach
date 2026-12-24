import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

async function openFilters(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Filters" }).click();
}

test("the filter decides which workout you get", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "10 min", exact: true }).click();
  await page.getByRole("button", { name: "Show 1 workout" }).click();
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(page.getByRole("heading", { name: "Quick pair" })).toBeVisible();
  await expect(page.getByText("1 workout fits")).toBeVisible();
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

test("the filter button stays clear of what you do next", async ({ page }) => {
  await page.goto("/");
  const start = page.getByRole("link", { name: "Start workout" });
  await expect(start).toBeInViewport({ ratio: 1 });
  const filters = await page
    .getByRole("button", { name: "Filters" })
    .boundingBox();
  const next = await start.boundingBox();
  expect((filters?.y ?? 0) + (filters?.height ?? 0)).toBeLessThan(next?.y ?? 0);
});

testAccessibility("today", async (page) => {
  await page.goto("/");
});

testAccessibility("choosing a filter", async (page) => {
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "Barbell" }).click();
});

testAccessibility("a filter that nothing fits", async (page) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/workouts");
  await page.getByRole("searchbox").fill("xyz");
  await openFilters(page);
  await page.getByRole("button", { name: "No workout fits" }).waitFor();
});
