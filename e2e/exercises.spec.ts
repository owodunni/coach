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

testAccessibility("the list of exercises", async (page) => {
  await page.goto("/exercises");
});

testAccessibility("an exercise", async (page) => {
  await page.goto("/exercises/burpee");
});
