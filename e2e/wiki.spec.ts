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
    page.getByRole("region", { name: "Every word" }).getByRole("link"),
  ).toHaveText(words);
});

test("leads from a word to what it is made of, and back", async ({ page }) => {
  await page.goto("/");
  await page.getByRole("link", { name: "Wiki" }).click();
  await page
    .getByRole("region", { name: "Every word" })
    .getByRole("link", { name: "Round", exact: true })
    .click();
  await expect(
    page.getByRole("heading", { name: "Round", exact: true }),
  ).toBeVisible();
  await page.getByRole("link", { name: /^Set, one or more/ }).click();
  await expect(page.getByRole("link", { name: /^Load, if any/ })).toBeVisible();
  await page
    .locator("section", { hasText: "Where it is used" })
    .getByRole("link", { name: "Round" })
    .click();
  await expect(
    page.getByRole("heading", { name: "Round", exact: true }),
  ).toBeVisible();
});

test("links the words in a text to their pages", async ({ page }) => {
  await page.goto("/wiki/skill");
  await expect(
    page.getByRole("link", { name: "Single-unders" }).first(),
  ).toHaveAttribute("href", "/exercises/single-under");
  await expect(
    page.getByRole("main").getByRole("link", { name: "skill", exact: true }),
  ).toHaveCount(0);
  await page
    .getByRole("link", { name: "exercise", exact: true })
    .first()
    .click();
  await expect(
    page.getByRole("heading", { name: "Exercise", exact: true }),
  ).toBeVisible();
  await page.getByRole("link", { name: "See all exercises" }).click();
  await expect(page.getByRole("heading", { name: "Exercises" })).toBeVisible();
});

test("draws a workout from the library, and leads to it", async ({ page }) => {
  await page.goto("/wiki");
  const blocks = page.getByRole("region", {
    name: "A workout is a list of blocks",
  });
  await expect(blocks.getByText("8 Burpees, 12 Sit-ups")).toBeVisible();
  await blocks.getByRole("link", { name: "Heavy fives" }).first().click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();
});

test("fits a narrow phone, tabs included on a narrow phone", async ({
  page,
}) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/wiki");
  const tabs = page.getByRole("navigation");
  await expect(tabs.getByRole("link")).toHaveCount(5);
  const wiki = page.getByRole("main");
  expect(await wiki.evaluate((el) => el.scrollWidth <= el.clientWidth)).toBe(
    true,
  );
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
