import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { skipExplanations, startWorkout } from "./actions.ts";
import { skip } from "./clockTime.ts";

testAccessibility("the profile", async (page) => {
  await page.goto("/profile");
});

test("the profile and the filter have the same equipment", async ({ page }) => {
  await page.goto("/profile");
  await page.getByRole("link", { name: "Equipment you have" }).click();
  await page.getByRole("button", { name: "Free weights" }).click();
  const dumbbells = page.getByRole("checkbox", { name: "Dumbbells" });
  await dumbbells.click();
  await expect(dumbbells).toBeChecked();

  await page.goto("/profile");
  const row = page.getByRole("link", { name: "Equipment you have" });
  await expect(row).toContainText("Dumbbells");

  await page.goto("/");
  await page.getByRole("button", { name: "Filters" }).click();
  await page.getByRole("button", { name: "Free weights" }).click();
  await expect(dumbbells).toBeChecked();
  await dumbbells.click();
  await expect(dumbbells).not.toBeChecked();

  await page.goto("/profile");
  await expect(row).toContainText("None yet");
});

test("shows what you trained today, and leads to your favourites", async ({
  page,
}) => {
  await skipExplanations(page);
  await page.clock.install({ time: new Date("2026-01-01T12:00:00") });
  await page.goto("/workouts/cindy");
  await page.getByRole("link", { name: "Profile" }).click();
  await expect(page.getByText(/^Do a workout/)).toBeVisible();
  const favourites = page.getByRole("button", { name: /^Favourite exercises/ });
  await favourites.click();
  await page.getByRole("button", { name: "Favourite: Air squats" }).click();
  await page.goBack();
  await page.goBack();

  await startWorkout(page);
  await skip(page, 180_000);
  await page.getByRole("button", { name: "Stop" }).click();
  await page.getByRole("link", { name: "Profile" }).click();
  await expect(page.getByRole("link", { name: "Thighs" })).toBeVisible();
  await expect(favourites).toContainText("Air squats");
  await favourites.click();
  await expect(
    page.getByRole("button", { name: "Favourites", exact: true }),
  ).toHaveAttribute("aria-pressed", "true");
  await expect(page.getByRole("main").getByText("Air squats")).toBeVisible();
});
