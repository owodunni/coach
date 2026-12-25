import { devices, expect, test } from "@playwright/test";

interface Box {
  readonly x: number;
  readonly y: number;
  readonly width: number;
  readonly height: number;
}

const { userAgent, viewport } = devices["iPhone 15"];

function middleOf(box: Box | null): { x: number; y: number } {
  if (box === null) {
    throw new Error("It is not on the screen.");
  }
  return { x: box.x + box.width / 2, y: box.y + box.height / 2 };
}

for (const { platform, use, screens } of [
  {
    platform: "Android",
    use: {},
    screens: ["/workouts", "/wiki"],
  },
  {
    platform: "iOS",
    use: { userAgent, viewport },
    screens: ["/workouts", "/blocks", "/wiki"],
  },
]) {
  test.describe(platform, () => {
    test.use({ ...use, viewport: { width: 390, height: 400 } });

    for (const screen of screens) {
      test(`the title and the icons of ${screen} stay at the top on ${platform}`, async ({
        page,
      }) => {
        await page.goto(screen);
        const title = page.getByRole("heading", { level: 1 }).locator("> span");
        const settings = page.getByRole("link", { name: "Settings" });
        await expect(title).toBeVisible();
        const icon = await settings.boundingBox();
        const scrolled = await page.locator("#screen").evaluate((element) => {
          element.scrollTo(0, element.scrollHeight);
          return element.scrollTop;
        });
        expect(scrolled).toBeGreaterThan(400);
        expect(await settings.boundingBox()).toEqual(icon);
        await expect
          .poll(async () => {
            const { x, y } = middleOf(await title.boundingBox());
            return [Math.round(x), Math.round(y - middleOf(icon).y)];
          })
          .toEqual([195, 0]);
      });
    }
  });
}
