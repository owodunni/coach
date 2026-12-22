import AxeBuilder from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import { answerGreetings } from "./fakeBackend.ts";

test("greets whoever types their name", async ({ page }) => {
  await answerGreetings(page);
  await page.goto("./");
  await page.getByLabel("Your name").fill(" Ada ");
  await page.getByRole("button", { name: "Greet" }).click();
  await expect(page.getByRole("status")).toHaveText("Hello, Ada!");
});

test("says so when the backend does not answer", async ({ page }) => {
  await page.goto("./");
  await page.getByLabel("Your name").fill("Ada");
  await page.getByRole("button", { name: "Greet" }).click();
  await expect(page.getByRole("status")).toContainText("Please try again");
});

for (const colorScheme of ["light", "dark"] as const) {
  test(`is accessible in ${colorScheme} mode`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await page.goto("./");
    await page.getByLabel("Your name").fill("Ada");
    await page.getByRole("button", { name: "Greet" }).click();
    await expect(page.getByRole("status")).toContainText("Please try again");
    const accessibility = await new AxeBuilder({ page }).analyze();
    expect(accessibility.violations).toEqual([]);
  });
}
