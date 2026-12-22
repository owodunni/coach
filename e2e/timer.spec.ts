import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { skip } from "./clockTime.ts";

test("runs a timer you set yourself", async ({ page }) => {
  await page.clock.install();
  await page.goto("/timer");
  await page.getByRole("button", { name: "EMOM" }).click();
  await page
    .getByRole("group", { name: "Minutes" })
    .getByRole("button", { name: "More" })
    .click();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 12_000);
  await expect(page.getByText("11 rounds left")).toBeVisible();
});

testAccessibility("the timer", async (page) => {
  await page.goto("/timer");
});
