import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openChanges, openFilters, startWorkout } from "./actions.ts";

test.use({ viewport: { width: 1280, height: 800 } });

test("a link opens beside the screen, which stays where it was", async ({
  page,
}) => {
  await page.goto("/workouts");
  const list = page.getByRole("main");
  const panel = page.getByRole("complementary", { name: "Side panel" });
  await expect(panel).toBeHidden();
  const cindy = list.getByRole("link", { name: "Cindy" });
  await cindy.scrollIntoViewIfNeeded();
  await cindy.click();
  await expect(panel.getByRole("heading", { name: "Cindy" })).toBeVisible();
  await expect(cindy).toBeInViewport();
  await panel.getByRole("link", { name: "Pull-ups" }).click();
  await expect(panel.getByRole("heading", { name: "Pull-ups" })).toBeVisible();

  await panel.getByRole("button", { name: "Back" }).click();
  await expect(panel.getByRole("heading", { name: "Cindy" })).toBeVisible();
  await expect(panel.getByRole("button", { name: "Back" })).toBeHidden();
  await panel.getByRole("link", { name: "Pull-ups" }).click();
  await panel.getByRole("button", { name: "Close" }).dblclick();
  await expect(panel).toBeHidden();
  await expect(page).toHaveURL("/workouts");
  await expect(cindy).toBeInViewport();
});

test("going back in the panel scrolls only the panel to where it was", async ({
  page,
}) => {
  await page.goto("/workouts");
  const list = page.locator("#screen");
  const panel = page.locator("#panel");
  await page.getByRole("link", { name: "Cindy" }).click();
  await panel.getByRole("link", { name: "Pull-ups" }).click();
  await expect(panel.getByRole("heading", { name: "Pull-ups" })).toBeVisible();
  const next = panel.getByRole("link", { name: "Scap pull-ups" });
  await panel.evaluate((element) => {
    element.scrollTo(0, 120);
  });
  await next.click();
  await expect(
    panel.getByRole("heading", { name: "Scap pull-ups" }),
  ).toBeVisible();
  await expect.poll(() => panel.evaluate((e) => e.scrollTop)).toBe(0);
  await list.evaluate((element) => {
    element.scrollTo(0, 300);
  });
  await panel.getByRole("button", { name: "Back" }).click();
  await expect.poll(() => panel.evaluate((e) => e.scrollTop)).toBe(120);
  expect(await list.evaluate((e) => e.scrollTop)).toBe(300);
});

test("a sheet opens beside the screen, which you can still use", async ({
  page,
}) => {
  await page.goto("/");
  const panel = page.getByRole("complementary", { name: "Side panel" });
  await openFilters(page);
  const sheet = panel.getByRole("dialog", { name: "Filters" });
  await sheet.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(sheet).toBeVisible();
  await expect(sheet.getByText(/workouts? fits?$/)).toBeVisible();
});

test("the button that opened the panel shows that it is open, and closes it", async ({
  page,
}) => {
  await page.goto("/workouts");
  const panel = page.getByRole("complementary", { name: "Side panel" });
  const filters = page.getByRole("button", { name: "Filters" });
  const settings = page.getByRole("button", { name: "Settings" });
  await filters.click();
  await expect(filters).toHaveAttribute("aria-expanded", "true");
  await settings.click();
  await expect(panel.getByRole("heading", { name: "Settings" })).toBeVisible();
  await expect(filters).toHaveAttribute("aria-expanded", "false");
  await expect(settings).toHaveAttribute("aria-expanded", "true");
  await settings.click();
  await expect(panel).toBeHidden();
  await expect(settings).toHaveAttribute("aria-expanded", "false");
  await expect(page).toHaveURL("/workouts");
});

test("changes and starts a workout beside the list, and comes back to both", async ({
  page,
}) => {
  await page.goto("/workouts");
  const panel = page.getByRole("complementary", { name: "Side panel" });
  const list = page.locator("#screen");
  await page.getByRole("link", { name: "Cindy" }).click();
  await list.evaluate((element) => {
    element.scrollTo(0, 300);
  });
  await openChanges(page);
  await panel.getByRole("button", { name: "Close" }).click();
  await expect(panel.getByRole("heading", { name: "Cindy" })).toBeVisible();
  await startWorkout(page);
  await expect(panel).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(panel.getByRole("heading", { name: "Cindy" })).toBeVisible();
  await expect.poll(() => list.evaluate((e) => e.scrollTop)).toBe(300);
});

test("stops the clock with the settings open beside it", async ({ page }) => {
  await page.goto("/workouts/cindy");
  const panel = page.getByRole("complementary", { name: "Side panel" });
  await startWorkout(page);
  await page.getByRole("button", { name: "Settings" }).click();
  await expect(panel.getByRole("heading", { name: "Settings" })).toBeVisible();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(page).toHaveURL("/workouts/cindy");
  await expect(panel).toBeHidden();
});

test("a change chosen in the panel leads back to the workout there", async ({
  page,
}) => {
  await page.goto("/workouts");
  const panel = page.getByRole("complementary", { name: "Side panel" });
  await page.getByRole("link", { name: "Cindy" }).click();
  await panel.getByRole("link", { name: "Pull-ups" }).click();
  await panel
    .getByRole("button", { name: /^Choose/ })
    .first()
    .click();
  await expect(
    panel.getByRole("heading", { name: /^Cindy with/ }),
  ).toBeVisible();
  await expect(panel.getByRole("button", { name: "Back" })).toBeHidden();
  await expect(page).toHaveURL(/^[^#]*\/workouts#1/);
});

test("saves and deletes your own with a page of the wiki open beside the editor", async ({
  page,
}) => {
  const panel = page.getByRole("complementary", { name: "Side panel" });
  const openWord = async (): Promise<void> => {
    await page.getByRole("main").locator("a[href^='/wiki/']").first().click();
    await expect(panel).toBeVisible();
  };
  await page.goto("/library");
  await page.getByRole("link", { name: "New exercise" }).click();
  await page.getByLabel("Name").fill("Ring rows");
  await page.getByLabel("Steps").fill("Hang.");
  await openWord();
  await expect(page.getByLabel("Name")).toHaveValue("Ring rows");
  await page.getByRole("button", { name: "Save" }).click();
  await expect(page.getByRole("heading", { name: "Ring rows" })).toBeVisible();
  await expect(page.getByLabel("Name")).toBeHidden();
  await page.goBack();
  await expect(page).toHaveURL("/library");

  await page.getByRole("link", { name: "Ring rows" }).click();
  await panel.getByRole("link", { name: "Edit" }).click();
  await openWord();
  await page.getByRole("button", { name: "Delete" }).click();
  await page.getByRole("button", { name: "Yes, delete it" }).click();
  await expect(page).toHaveURL("/library");
  await expect(page.getByRole("link", { name: "Ring rows" })).toHaveCount(0);
});

test("deleting today's own workout with the wiki open beside the editor leads back to Today", async ({
  page,
}) => {
  await page.goto("/");
  const edit = page.getByRole("link", { name: "Edit workout" });
  await edit.click();
  await page.getByLabel("Name").fill("Mine today");
  await page.getByRole("button", { name: "Save" }).click();
  await edit.click();
  await page.getByRole("main").locator("a[href^='/wiki/']").first().click();
  await expect(
    page.getByRole("complementary", { name: "Side panel" }),
  ).toBeVisible();
  await page.getByRole("button", { name: "Delete" }).click();
  await page.getByRole("button", { name: "Yes, delete it" }).click();
  await expect(page).toHaveURL("/");
  await expect(edit).toBeVisible();
});

test("shows what was beside the screen in full when the tablet is turned", async ({
  page,
}) => {
  await page.goto("/library");
  await page.getByRole("link", { name: "Burpees" }).click();
  const title = page.getByRole("heading", { level: 1 });
  await expect(title).toHaveText(["Library", "Burpees"]);
  await page.setViewportSize({ width: 600, height: 1000 });
  await expect(title).toHaveText(["Burpees"]);
  await page.setViewportSize({ width: 930, height: 420 });
  await expect(title).toHaveText(["Burpees"]);
  await page.getByRole("button", { name: "Back" }).click();
  await expect(title).toHaveText(["Library"]);
});

test("the keyboard of the tablet does not close the side panel", async ({
  page,
}) => {
  await page.goto("/library");
  await page.getByRole("link", { name: "Burpees" }).click();
  const title = page.getByRole("heading", { level: 1 });
  await page.setViewportSize({ width: 1280, height: 420 });
  await expect(page.locator("#screen")).toHaveJSProperty("clientHeight", 420);
  await expect(title).toHaveText(["Library", "Burpees"]);
});

testAccessibility("a workout beside Today", async (page) => {
  await page.goto("/");
  await page
    .getByRole("main")
    .getByRole("heading")
    .getByRole("link")
    .first()
    .click();
  await page.getByRole("complementary").waitFor();
});
