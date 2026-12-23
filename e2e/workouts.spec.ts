import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { skip } from "./clockTime.ts";

test("leads from the list to what a workout means", async ({ page }) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Fran" }).click();
  await expect(page.getByRole("heading", { name: "Fran" })).toBeVisible();
  await expect(page.getByText("Finish all the work")).toBeVisible();
});

test("takes you through every block of a workout", async ({ page }) => {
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

test("scales a block and ends with its score", async ({ page }) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-air");
  await page.getByText("Change an exercise").click();
  await page.getByRole("button", { name: "Lighter" }).click();
  const rating = page.locator("summary", { hasText: "Scaled" });
  await expect(rating).toBeVisible();
  await page.getByRole("link", { name: "Toes-to-bar" }).click();
  await page.goBack();
  await expect(rating).toBeVisible();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await expect(page.getByText("Deadlifts, lighter")).toBeVisible();
  await skip(page, 731_000);
  await expect(page.getByText("Completed, Scaled")).toBeVisible();
});

test("asks for what the clock cannot know", async ({ page }) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 60_000);
  await page.getByRole("button", { name: "Round done" }).click();
  await skip(page, 1_200_000);
  await page.getByLabel("Extra reps").fill("12");
  await expect(page.getByText("1 round + 12, Rx")).toBeVisible();
});

test("says which exercise belongs to which round", async ({ page }) => {
  await page.goto("/workouts/core-forty");
  await expect(page.getByRole("heading", { level: 3 })).toHaveText([
    "Round 1",
    "Round 2",
  ]);
  await expect(page.getByText("Then start over.")).toBeVisible();
});

testAccessibility("the list of workouts", async (page) => {
  await page.goto("/workouts");
});

testAccessibility("a workout", async (page) => {
  await page.goto("/workouts/heavy-fives");
});

testAccessibility("choosing a change", async (page) => {
  await page.goto("/workouts/heavy-air");
  await page.getByText("Change an exercise").click();
});

testAccessibility("the score of a workout", async (page) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 1_300_000);
  await page.getByLabel("Extra reps").waitFor();
});

testAccessibility("the clock between two blocks", async (page) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-fives");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 310_000);
  await page.getByRole("button", { name: "Next: Skill" }).waitFor();
});
