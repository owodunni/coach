import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("says that importing comes later", async ({ page }) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Import a workout" }).click();
  await expect(page.getByRole("status")).toContainText("Coming later");
  await expect(page.getByLabel("Workout from your box")).toBeDisabled();
  await expect(page.getByRole("button", { name: "Import" })).toBeDisabled();
});

testAccessibility("the import", async (page) => {
  await page.goto("/import");
});
