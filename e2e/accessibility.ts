import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

/** In one test, because showing the screen takes longer than scanning it. */
export function testAccessibility(
  screen: string,
  show: (page: Page) => Promise<void>,
): void {
  test(`${screen} is accessible`, async ({ page }) => {
    await page.emulateMedia({ colorScheme: "light" });
    await show(page);
    await expect(page.getByRole("heading", { level: 1 }).first()).toBeVisible();
    for (const colorScheme of ["light", "dark"] as const) {
      await page.emulateMedia({ colorScheme });
      const { violations } = await new AxeBuilder({ page }).analyze();
      expect(violations, `in ${colorScheme} mode`).toEqual([]);
    }
  });
}
