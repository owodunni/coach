import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { unfoldGroup } from "./actions.ts";

test.use({ storageState: { cookies: [], origins: [] } });

const welcome = { name: "Welcome to Coach" };
const go = { name: "Show today’s workout" };

test("asks for your equipment the first time, and the settings lead back to it", async ({
  page,
}) => {
  await page.goto("/");
  await expect(page.getByRole("heading", welcome)).toBeVisible();
  await expect(page.getByRole("navigation")).toBeHidden();
  await unfoldGroup(page, "Free weights");
  await page.getByRole("checkbox", { name: "Kettlebell" }).click();
  await page.getByRole("button", go).click();
  await expect(page).toHaveURL("/");
  await expect(page.getByRole("button", { name: "Filters, 1" })).toBeVisible();

  await page.reload();
  await page.getByRole("link", { name: "Settings" }).click();
  await page.getByRole("link", { name: "Your equipment Kettlebell" }).click();
  await page.getByRole("checkbox", { name: "All machines" }).click();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(
    page.getByRole("link", { name: /^Your equipment \d+ pieces/ }),
  ).toBeVisible();
});

test("comes back until you go on, also without equipment", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", welcome)).toBeVisible();
  await page.goto("/");
  await page.getByRole("button", go).click();
  await expect(page.getByRole("button", { name: "Filters" })).toBeVisible();
  await page.goto("/");
  await expect(page.getByRole("button", { name: "Filters" })).toBeVisible();
  await expect(page.getByRole("heading", welcome)).toBeHidden();
});

testAccessibility("the welcome", async (page) => {
  await page.goto("/");
  await unfoldGroup(page, "Free weights");
});
