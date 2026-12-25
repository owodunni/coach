import { devices, expect, test } from "@playwright/test";

const { userAgent, viewport } = devices["iPhone 15"];

for (const { platform, use, screens } of [
  {
    platform: "Android",
    use: {},
    screens: ["/workouts", "/wiki"],
  },
  {
    platform: "iOS",
    use: { userAgent, viewport },
    screens: ["/blocks", "/wiki"],
  },
]) {
  test.describe(platform, () => {
    test.use({ ...use, viewport: { width: 390, height: 400 } });

    for (const screen of screens) {
      test(`the title and the icons of ${screen} stay at the top on ${platform}`, async ({
        page,
      }) => {
        await page.goto(screen);
        const title = page.getByRole("heading", { level: 1 });
        const settings = page.getByRole("link", { name: "Settings" });
        await expect(title).toBeVisible();
        const before = await settings.boundingBox();
        const scrolled = await page.locator("#screen").evaluate((element) => {
          element.scrollTo(0, element.scrollHeight);
          return element.scrollTop;
        });
        expect(scrolled).toBeGreaterThan(400);
        expect((await title.boundingBox())?.y).toBe(0);
        expect(await settings.boundingBox()).toEqual(before);
      });
    }
  });
}
