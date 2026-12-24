import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { expectNoSidewaysScroll } from "./actions.ts";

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

testAccessibility("an article", async (page) => {
  await page.goto("/wiki/workout");
});
