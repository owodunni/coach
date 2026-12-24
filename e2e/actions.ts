import { expect, type Locator, type Page } from "@playwright/test";

export async function openFilters(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Filters" }).click();
}

export async function unfoldGroup(page: Page, group: string): Promise<void> {
  await page.getByRole("button", { name: group }).click();
}

export async function openChanges(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Change", exact: true }).click();
}

export async function startClock(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Start the clock" }).click();
}

export async function expectNoSidewaysScroll(part: Locator): Promise<void> {
  expect(await part.evaluate((el) => el.scrollWidth <= el.clientWidth)).toBe(
    true,
  );
}
