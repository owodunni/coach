import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("shows which commit is running", async ({ page }) => {
  await page.goto("/");
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();
  await expect(
    page.getByRole("link", { name: /^[0-9a-f]{7}$/ }),
  ).toHaveAttribute("href", /\/coach\/commit\/[0-9a-f]{40}$/);
  await expect(page.getByRole("heading", { name: "Android app" })).toBeHidden();
});

testAccessibility("the settings", async (page) => {
  await page.goto("/settings");
  await page.getByRole("heading", { name: "Web app" }).waitFor();
});
