import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("the filter decides which workout you get", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  await page.getByText("Filters").click();
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "10 min", exact: true }).click();
  await expect(page.getByRole("heading", { name: "Quick pair" })).toBeVisible();
});

testAccessibility("today", async (page) => {
  await page.goto("/");
});
