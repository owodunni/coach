import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("leads from the list to what a workout means", async ({ page }) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Fran" }).click();
  await expect(page.getByRole("heading", { name: "Fran" })).toBeVisible();
  await expect(page.getByText("Finish all the work")).toBeVisible();
});

testAccessibility("the list of workouts", async (page) => {
  await page.goto("/workouts");
});

testAccessibility("a workout", async (page) => {
  await page.goto("/workouts/fran");
});
