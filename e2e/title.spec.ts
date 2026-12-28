import { expect, test, type Locator } from "@playwright/test";

test.use({ viewport: { width: 390, height: 400 } });

async function middleOf(element: Locator): Promise<{ x: number; y: number }> {
  return element.evaluate((node) => {
    const { x, y, width, height } = node.getBoundingClientRect();
    return { x: Math.round(x + width / 2), y: Math.round(y + height / 2) };
  });
}

for (const screen of ["/timer", "/exercises/toes-to-bar", "/wiki"]) {
  test(`the title and the icons of ${screen} stay at the top`, async ({
    page,
  }) => {
    await page.goto(screen);
    const settings = page.getByRole("link", { name: "Settings" });
    const icon = await middleOf(settings);
    await page.locator("#screen").evaluate((element) => {
      element.scrollTo(0, 400);
    });
    const title = page.getByRole("heading", { level: 1 }).locator("> span");
    await expect.poll(() => middleOf(title)).toEqual({ x: 195, y: icon.y });
    expect(await middleOf(settings)).toEqual(icon);
  });
}
