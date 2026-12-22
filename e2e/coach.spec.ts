import { expect, test } from "@playwright/test";

test("goes from the workout of the day to the clock and back", async ({
  page,
}) => {
  await page.goto("/");
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await page.getByRole("link", { name: "Start workout" }).click();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  await expect(page.getByRole("navigation")).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();
});
