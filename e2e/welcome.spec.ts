import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { swipe, unfoldGroup } from "./actions.ts";

test.use({ storageState: { cookies: [], origins: [] } });

const today = { name: "Workout of the day" };
const welcome = { name: "Welcome to Coach" };

async function expectStep(page: Page, step: number): Promise<void> {
  await expect(page.getByRole("status")).toHaveText(
    `Step ${String(step)} of 3`,
  );
}

async function next(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Next" }).click();
}

test("asks for your equipment and colours the first time, and the settings lead back to them", async ({
  page,
}) => {
  await page.goto("/");
  await expect(page.getByRole("heading", welcome)).toBeInViewport();
  await expect(page.getByRole("navigation")).toBeHidden();
  await next(page);
  await expectStep(page, 2);
  await unfoldGroup(page, "Free weights");
  await page.getByRole("checkbox", { name: "Kettlebell" }).click();
  await next(page);
  await expectStep(page, 3);
  await page.getByRole("button", { name: "Violet" }).click();
  await page.getByRole("button", { name: "Show today’s workout" }).click();
  await expect(page).toHaveURL("/");
  await expect(page.getByRole("button", { name: "Filters, 1" })).toBeVisible();

  await page.reload();
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(
    page.getByRole("group", { name: "Theme · Violet" }),
  ).toBeVisible();
  await page.getByRole("link", { name: "Your equipment Kettlebell" }).click();
  await page.getByRole("checkbox", { name: "All machines" }).click();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(
    page.getByRole("link", { name: /^Your equipment \d+ pieces/ }),
  ).toBeVisible();
});

test("goes one step at a time when you swipe, and back", async ({ page }) => {
  await page.goto("/");
  await expectStep(page, 1);
  const equipment = page.getByRole("heading", { name: "Your equipment" });
  await swipe(page, page.getByText("A clock you can follow by ear"), {
    distance: -80,
    seconds: 0.1,
    sideways: true,
  });
  await expectStep(page, 2);
  await expect(equipment).toBeInViewport({ ratio: 1 });
  await swipe(page, equipment, {
    distance: 200,
    seconds: 0.1,
    sideways: true,
  });
  await expectStep(page, 1);
  await expect(page.getByRole("heading", welcome)).toBeInViewport({ ratio: 1 });
});

test("comes back until you skip it", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("heading", welcome)).toBeVisible();
  await page.goto("/");
  await page.getByRole("button", { name: "Skip" }).click();
  await expect(page.getByRole("heading", today)).toBeVisible();
  await page.goto("/");
  await expect(page.getByRole("heading", today)).toBeVisible();
});

testAccessibility("the welcome", async (page) => {
  await page.goto("/");
  await unfoldGroup(page, "Free weights");
});
