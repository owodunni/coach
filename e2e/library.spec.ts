import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { expectNoSidewaysScroll, openFilters, unfoldGroup } from "./actions.ts";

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

test("shows the chosen zone and equipment when you come back from an exercise", async ({
  page,
}) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/library");
  await openFilters(page);
  await unfoldGroup(page, "Bars, rings and bodyweight");
  await page.getByRole("checkbox", { name: "Pull-up bar" }).click();
  await page.getByRole("button", { name: /^Show \d+ exercises$/ }).click();
  const zone = page.getByRole("button", { name: "Core" });
  await expect(zone).not.toBeInViewport();
  await zone.click();
  await expect(page.getByRole("link", { name: /^Pull-ups/ })).toBeHidden();
  await expect(page.getByRole("link", { name: /^Sit-ups/ })).toBeHidden();
  await page.getByRole("link", { name: /^Toes-to-bar/i }).click();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(zone).toHaveAttribute("aria-pressed", "true");
  await expect(zone).toBeInViewport({ ratio: 1 });
  await expect(page.getByRole("button", { name: "Filters, 1" })).toBeVisible();
});

test("keeps long rows inside a narrow phone", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/library");
  const main = page.getByRole("main");
  await expect(main.getByRole("link").first()).toBeVisible();
  await expectNoSidewaysScroll(main);
});

testAccessibility("the library", async (page) => {
  await page.goto("/library");
});
