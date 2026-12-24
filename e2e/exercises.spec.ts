import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("explains an exercise and links to videos", async ({ page }) => {
  await page.goto("/library");
  await page.getByRole("link", { name: /^Thrusters/ }).click();
  await expect(
    page.getByRole("listitem").filter({ hasText: /^Equipment/ }),
  ).toContainText("Barbell");
  await expect(page.getByRole("link", { name: "Find videos" })).toHaveAttribute(
    "href",
    /youtube\.com.*Thrusters/,
  );
});

test("offers skills, scalings and substitutes for an exercise", async ({
  page,
}) => {
  await page.goto("/exercises/double-under");
  await expect(page.getByText("twice as many single-unders")).toBeVisible();
  await expect(page.getByRole("link", { name: "Jumping jacks" })).toBeVisible();
  await page.getByRole("link", { name: "Single-unders" }).click();
  await expect(
    page.getByRole("heading", { name: "Single-unders" }),
  ).toBeVisible();
});

test("leads from an exercise to the workouts that use it", async ({ page }) => {
  await page.goto("/exercises/pull-up");
  const workouts = page.locator("section", { hasText: "Workouts with it" });
  await expect(workouts.getByRole("link", { name: "Annie" })).toHaveCount(0);
  await workouts.getByRole("link", { name: "Cindy" }).click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();
});

testAccessibility("an exercise", async (page) => {
  await page.goto("/exercises/double-under");
});
