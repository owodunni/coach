import { readFileSync } from "node:fs";
import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test("explains the same words as docs/language.md", async ({ page }) => {
  const [definitions = ""] = readFileSync("docs/language.md", "utf8").split(
    "## Words to avoid",
  );
  const words = [...definitions.matchAll(/(?<=^ *- \*\*).+?(?=\*\*)/gm)].map(
    String,
  );
  await page.goto("/wiki");
  await expect(
    page.getByRole("listitem").locator("a > :first-child"),
  ).toHaveText(words);
});

test("leads from a word to what it is made of, and back", async ({ page }) => {
  await page.goto("/");
  await page.getByRole("link", { name: "Wiki" }).click();
  await page.getByRole("link", { name: /^Round One pass/ }).click();
  await expect(page.getByRole("heading", { name: "Round" })).toBeVisible();
  await page.getByRole("link", { name: /^Set, one or more/ }).click();
  await expect(page.getByRole("link", { name: /^Load, if any/ })).toBeVisible();
  await page
    .locator("section", { hasText: "Where it is used" })
    .getByRole("link", { name: "Round" })
    .click();
  await expect(page.getByRole("heading", { name: "Round" })).toBeVisible();
});

test("shows every tab on a narrow phone", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/wiki");
  const tabs = page.getByRole("navigation");
  await expect(tabs.getByRole("link")).toHaveCount(5);
  expect(await tabs.evaluate((nav) => nav.scrollWidth <= nav.clientWidth)).toBe(
    true,
  );
});

testAccessibility("the wiki", async (page) => {
  await page.goto("/wiki");
});

testAccessibility("an article", async (page) => {
  await page.goto("/wiki/workout");
});
