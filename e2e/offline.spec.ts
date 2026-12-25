import { expect, test } from "@playwright/test";
import { startWorkout } from "./actions.ts";

test.use({ serviceWorkers: "allow" });

test("starts and runs a workout without a network", async ({
  page,
  context,
}) => {
  await page.goto("/");
  await page.evaluate(() => navigator.serviceWorker.ready);
  await context.setOffline(true);
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await expect(page.getByRole("timer")).toBeVisible();
  await page.goto("/settings");
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();
});
