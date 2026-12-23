import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("explains an exercise and links to videos", async ({ page }) => {
  await page.goto("/exercises");
  await page.getByRole("link", { name: "Thrusters" }).click();
  await expect(page.getByText("Equipment: Barbell")).toBeVisible();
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

testAccessibility("the list of exercises", async (page) => {
  await page.goto("/exercises");
});

testAccessibility("an exercise", async (page) => {
  await page.goto("/exercises/double-under");
});
