import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";

export function testAccessibility(
  screen: string,
  show: (page: Page) => Promise<void>,
): void {
  test(`${screen} is accessible`, async ({ page }) => {
    await page.emulateMedia({ colorScheme: "light" });
    await show(page);
    const title = page.getByRole("heading", { level: 1 }).first();
    await expect(title).toBeVisible();
    const shown = await title.innerText();
    for (const colorScheme of ["light", "dark"] as const) {
      await page.emulateMedia({ colorScheme });
      const { violations } = await new AxeBuilder({ page }).analyze();
      expect(violations, `in ${colorScheme} mode`).toEqual([]);
    }
    // A running clock could have gone on to its next phase.
    await expect(title).toHaveText(shown);
  });
}
