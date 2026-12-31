import { expect, type Locator, type Page, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { unfoldGroup } from "./actions.ts";

test.use({ storageState: { cookies: [], origins: [] } });

const welcome = "Welcome to Coach";
const time = "How much time do you have?";
const equipment = "What equipment do you have?";
const exercises = "Which exercises do you love or avoid?";

async function press(page: Page, name: string): Promise<void> {
  await page.getByRole("button", { name, exact: true }).click();
}

function title(page: Page): Locator {
  return page.getByRole("heading", { level: 1 });
}

function saved(page: Page, name: string): Promise<string | null> {
  return page.evaluate((key) => localStorage.getItem(key), `saved-${name}`);
}

test("the first workout fits what you answered, and no other was shown before it", async ({
  page,
}) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  await expect(title(page)).toHaveText(welcome);
  await press(page, "Get started");
  await expect(title(page)).toHaveText(time);
  await expect(page.getByRole("navigation")).toBeHidden();
  await press(page, "30");
  await press(page, "Next");
  await expect(title(page)).toHaveText(equipment);
  await expect(title(page)).toBeFocused();
  await unfoldGroup(page, "Free weights");
  // The first star of equipment is explained elsewhere, but not here.
  await press(page, "Favourite: Dumbbells");
  await expect(page.getByRole("checkbox", { name: "Dumbbells" })).toBeChecked();

  await page.goBack();
  await expect(title(page)).toHaveText(time);
  await expect(page.getByRole("button", { name: "30" })).toHaveAttribute(
    "aria-pressed",
    "true",
  );
  await press(page, "Next");
  await press(page, "Next");
  await expect(title(page)).toHaveText(exercises);
  await press(page, "Avoid: Burpees");
  await expect(
    page.getByRole("button", { name: "Avoid: Burpees" }),
  ).toHaveAttribute("aria-pressed", "true");
  await expect(page.getByRole("dialog")).toBeHidden();
  await page.getByRole("button", { name: "Favourite: Burpees" }).press("Enter");
  await expect(page.getByText("Stop avoiding it first.")).toBeVisible();
  expect(await saved(page, "choices")).toBeNull();
  expect(await saved(page, "history")).toBeNull();

  await press(page, "Show today’s workout");
  await expect(title(page)).toHaveText("Workout of the day");
  await expect(
    page.getByRole("button", { name: "Filters, 30 min" }),
  ).toBeVisible();
  const main = page.getByRole("main");
  await expect(main.getByRole("link", { name: "Dumbbells" })).toBeVisible();
  await expect(main).not.toContainText("Burpees");
  const workout = main.getByRole("heading", { level: 2 }).first();
  const name = await workout.innerText();
  expect(JSON.parse((await saved(page, "history")) ?? "[]")).toMatchObject([
    { recommended: { name } },
  ]);
  await page.reload();
  await expect(workout).toHaveText(name);
});

test("closing it half-way keeps what you chose, and it does not come back", async ({
  page,
}) => {
  await page.goto("/");
  await press(page, "Get started");
  await press(page, "≤15");
  await press(page, "Next");
  await press(page, "Close");
  await expect(title(page)).toHaveText("Workout of the day");
  await expect(
    page.getByRole("button", { name: "Filters, ≤15 min" }),
  ).toBeVisible();
  await page.goto("/");
  await expect(title(page)).toHaveText("Workout of the day");
});

test("a double tap goes one step on, and a reload before any answer starts again", async ({
  page,
}) => {
  await page.goto("/");
  await page.getByRole("button", { name: "Get started" }).dblclick();
  await expect(title(page)).toHaveText(time);
  await page.reload();
  await expect(title(page)).toHaveText(welcome);
});

test("a link to a workout on a new install leads there", async ({ page }) => {
  await page.goto("/workouts/cindy");
  await expect(title(page)).toHaveText("Cindy");
  await page.getByRole("link", { name: "Today" }).click();
  await expect(title(page)).toHaveText("Workout of the day");
});

testAccessibility("the introduction", async (page) => {
  await page.goto("/");
  await press(page, "Get started");
  await press(page, "Skip");
  await press(page, "No equipment");
  await press(page, "Avoid: Burpees");
});
