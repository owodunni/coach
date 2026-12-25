import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

export function testAccessibility(
  screen: string,
  show: (page: Page) => Promise<void>,
): void {
  for (const colorScheme of ["light", "dark"] as const) {
    test(`${screen} is accessible in ${colorScheme} mode`, async ({ page }) => {
      await page.emulateMedia({ colorScheme });
      await show(page);
      await expect(
        page.getByRole("heading", { level: 1 }).first(),
      ).toBeVisible();
      const accessibility = await new AxeBuilder({ page }).analyze();
      expect(accessibility.violations).toEqual([]);
    });
  }
}
