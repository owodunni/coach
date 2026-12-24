import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("finds exercises and words together, titles first", async ({ page }) => {
  await page.goto("/library");
  const found = page.getByRole("main").getByRole("listitem");
  await expect(found.nth(0)).toContainText(/^Air squats.*Exercise$/);
  await expect(found.nth(1)).toContainText(/^AMRAP.*Word$/);
  await page
    .getByRole("searchbox", { name: "Search exercises and words" })
    .fill(" REP ");
  await expect(found.first()).toContainText("Rep scheme");
  await expect(found.filter({ hasText: "Strength" })).toBeVisible();
  await expect(found.filter({ hasText: "Air squats" })).toHaveCount(0);
});

test("says so when nothing matches", async ({ page }) => {
  await page.goto("/library");
  await page.getByRole("searchbox").fill("xyzzy");
  await expect(page.getByRole("status")).toHaveText(
    "No exercise or word matches.",
  );
});

test("keeps your search when you come back from an article", async ({
  page,
}) => {
  await page.goto("/library");
  await page.getByRole("button", { name: "Words" }).click();
  await page.getByRole("searchbox").fill("round");
  await page.getByRole("link", { name: /^Round One pass/ }).click();
  await expect(
    page.getByRole("heading", { name: "Round", exact: true }),
  ).toBeVisible();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(page.getByRole("searchbox")).toHaveValue("round");
  await expect(page.getByRole("button", { name: "Words" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
});

test("is what the old address of the exercises shows", async ({ page }) => {
  await page.goto("/exercises");
  await expect(page.getByRole("heading", { name: "Library" })).toBeVisible();
});

test("keeps long rows inside a narrow phone", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/library");
  const main = page.getByRole("main");
  await expect(main.getByRole("link").first()).toBeVisible();
  expect(await main.evaluate((el) => el.scrollWidth <= el.clientWidth)).toBe(
    true,
  );
});

testAccessibility("the library", async (page) => {
  await page.goto("/library");
});

testAccessibility("the library while searching", async (page) => {
  await page.goto("/library");
  await page.getByRole("searchbox").fill("rep");
});

testAccessibility("the library without a match", async (page) => {
  await page.goto("/library");
  await page.getByRole("searchbox").fill("xyzzy");
});
