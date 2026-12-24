import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { expectNoSidewaysScroll } from "./actions.ts";

test("says what each block is scored by", async ({ page }) => {
  await page.goto("/wiki/score");
  const scores = page.locator("section", { hasText: "For example" });
  await expect(scores.locator("div", { hasText: /^AMRAP/ })).toContainText(
    "Rounds plus extra repetitions",
  );
  await expect(scores.locator("div", { hasText: /^Strength/ })).toContainText(
    "The heaviest load",
  );
});

test("leads from a word to what it is made of, and back", async ({ page }) => {
  await page.goto("/");
  await page
    .getByRole("link", { name: "Workout of the day", exact: true })
    .click();
  await page.getByRole("link", { name: /^The language of CrossFit/ }).click();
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

test("opens from the library", async ({ page }) => {
  await page.goto("/");
  await page.getByRole("link", { name: "Library", exact: true }).click();
  await page.getByRole("link", { name: /^The language of CrossFit/ }).click();
  await expect(
    page.getByRole("heading", { name: "The language of CrossFit" }),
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
  await page.getByRole("link", { name: "See all exercises and words" }).click();
  await expect(page.getByRole("heading", { name: "Library" })).toBeVisible();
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

test("fits a narrow phone, tabs included", async ({ page }) => {
  await page.setViewportSize({ width: 320, height: 640 });
  await page.goto("/wiki");
  const tabs = page.getByRole("navigation");
  await expect(tabs.getByRole("link")).toHaveCount(4);
  await expectNoSidewaysScroll(page.getByRole("main"));
  await expectNoSidewaysScroll(tabs);
});

test("has its header fill the screen behind the status bar", async ({
  page,
}) => {
  const browser = await page.context().newCDPSession(page);
  await browser.send("Emulation.setSafeAreaInsetsOverride", {
    insets: { top: 40 },
  });
  for (const { address, onHero } of [
    { address: "/wiki", onHero: true },
    { address: "/wiki/round", onHero: true },
    { address: "/wiki/nothing", onHero: false },
    { address: "/library", onHero: false },
  ]) {
    await page.goto(address);
    const title = page.getByRole("heading", { level: 1 });
    await expect(title).toBeVisible();
    expect((await title.boundingBox())?.y).toBeGreaterThanOrEqual(40);
    const [behindStatusBar, hero] = await page.evaluate(() => {
      const probe = document.createElement("div");
      probe.style.color = "var(--color-hero)";
      document.body.append(probe);
      const top = document.elementFromPoint(100, 20);
      return [
        top && getComputedStyle(top).backgroundColor,
        getComputedStyle(probe).color,
      ];
    });
    expect(behindStatusBar === hero).toBe(onHero);
  }
});

testAccessibility("the wiki", async (page) => {
  await page.goto("/wiki");
});

testAccessibility("an article", async (page) => {
  await page.goto("/wiki/workout");
});
