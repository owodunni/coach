import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { expectNoSidewaysScroll } from "./actions.ts";

test("keeps your search when you come back from an article", async ({
  page,
}) => {
  await page.goto("/library");
  await page.getByRole("button", { name: "Words" }).click();
  await page.getByRole("searchbox").fill("round");
  await page.getByRole("link", { name: /^Round One pass/ }).click();
  await expect(
    page.getByRole("heading", { name: "Round", exact: true }),
  ).toBeVisible();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(page.getByRole("searchbox")).toHaveValue("round");
  await expect(page.getByRole("button", { name: "Words" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
});

test("keeps long rows inside a narrow phone", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/library");
  const main = page.getByRole("main");
  await expect(main.getByRole("link").first()).toBeVisible();
  await expectNoSidewaysScroll(main);
});

testAccessibility("the library", async (page) => {
  await page.goto("/library");
});
