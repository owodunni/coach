import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { skip } from "./clockTime.ts";

test("leads from the list to what a workout means", async ({ page }) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Fran" }).click();
  await expect(page.getByRole("heading", { name: "Fran" })).toBeVisible();
  await expect(page.getByText("Finish all the work")).toBeVisible();
});

test("takes you through every part of a workout", async ({ page }) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-fives");
  await expect(page.getByRole("heading", { level: 2 })).toHaveText([
    "Warm-up",
    "Skill",
    "Strength",
    "Metcon",
  ]);
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 310_000);
  await page.getByRole("button", { name: "Next: Skill" }).click();
  await expect(page.getByText("Hip hinges")).toBeVisible();
  await page.getByRole("button", { name: "Pause" }).click();
  await page.getByRole("button", { name: "Next: Strength" }).click();
  await skip(page, 12_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  await expect(page.getByText("5 rounds left")).toBeVisible();
});

testAccessibility("the list of workouts", async (page) => {
  await page.goto("/workouts");
});

testAccessibility("a workout", async (page) => {
  await page.goto("/workouts/heavy-fives");
});

testAccessibility("the clock between two parts", async (page) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-fives");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 310_000);
  await page.getByRole("button", { name: "Next: Skill" }).waitFor();
});
