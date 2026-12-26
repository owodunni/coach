import { expect, type Page, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openChanges } from "./actions.ts";

async function change(page: Page, label: string): Promise<void> {
  await page
    .getByRole("dialog")
    .getByRole("button", { name: label, exact: true })
    .first()
    .click();
}

async function heading(page: Page, name: string): Promise<void> {
  await expect(page.getByRole("heading", { name, exact: true })).toBeVisible();
}

test("a change makes a remix, and going back never leads to the original in its place", async ({
  page,
}) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Cindy" }).click();
  await openChanges(page);
  await change(page, "On your knees");
  await change(page, "To a bench or plyo box");
  await page.getByRole("button", { name: "Done" }).click();
  await heading(
    page,
    "Cindy with push-ups on your knees and air squats to a bench or plyo box",
  );
  await expect(page).toHaveURL("/workouts/own-1");
  await page.reload();
  await expect(page.getByText("Scaled with your changes")).toBeVisible();

  await page
    .getByRole("main")
    .getByRole("link", { name: "Cindy", exact: true })
    .click();
  await expect(page.getByText("Rx as prescribed")).toBeVisible();
  await page.goBack();
  await expect(page).toHaveURL("/workouts/own-1");
  await page.goBack();
  await heading(page, "Workouts");
  await expect(page.getByRole("link", { name: /^Cindy/ })).toHaveCount(2);
});

test("a remix is gone when you change it back, wherever you are", async ({
  page,
}) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Cindy" }).click();
  await openChanges(page);
  await change(page, "On your knees");
  await page.goBack();
  await heading(page, "Cindy with push-ups on your knees");
  await page.getByRole("button", { name: "Do Push-ups as prescribed" }).click();
  await heading(page, "Cindy");
  await expect(page).toHaveURL("/workouts/cindy");
  await page.goBack();
  await expect(page.getByRole("link", { name: /^Cindy/ })).toHaveCount(1);
});

test("the same change again leads to the remix that you have", async ({
  page,
}) => {
  for (const change of ["first", "again"]) {
    await test.step(change, async () => {
      await page.goto("/workouts/cindy");
      await openChanges(page);
      await page
        .getByRole("dialog")
        .getByRole("button", { name: "On your knees" })
        .click();
      await page.getByRole("button", { name: "Done" }).click();
      await heading(page, "Cindy with push-ups on your knees");
      await expect(page).toHaveURL("/workouts/own-1");
    });
  }
});

test("today's workout stays today's when you change it, also after a restart", async ({
  page,
}) => {
  await page.goto("/");
  const card = page.getByRole("main").getByRole("heading", { level: 2 });
  const original = await card.first().innerText();
  await openChanges(page);
  const options = page.getByRole("dialog").getByRole("button", {
    pressed: false,
  });
  await options.first().click();
  await page.getByRole("button", { name: "Done" }).click();
  const remixed = new RegExp(`^${original}( with|,)`);
  await expect(card.first()).toHaveText(remixed);
  await page.reload();
  await expect(card.first()).toHaveText(remixed);
  await page
    .getByRole("button", { name: /as prescribed$/ })
    .first()
    .click();
  await expect(card.first()).toHaveText(original);
});

test("editing a workout makes a remix, and editing it back leads to the original", async ({
  page,
}) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "Cindy" }).click();
  await page.getByRole("link", { name: "Edit" }).click();
  const time = page.getByRole("group", { name: "Time", exact: true });
  await time.getByRole("button", { name: "Less" }).click();
  await expect(page.getByLabel("Name")).toHaveValue("Cindy in 19 min");
  await page.getByRole("button", { name: "Save" }).click();
  await heading(page, "Cindy in 19 min");
  await expect(page).toHaveURL("/workouts/own-1");
  await page.reload();
  await expect(page.getByText("Scaled with your changes")).toBeVisible();

  await page.getByRole("link", { name: "Edit" }).click();
  await time.getByRole("button", { name: "More" }).click();
  await page.getByRole("button", { name: "Save" }).click();
  await heading(page, "Cindy");
  await expect(page).toHaveURL("/workouts/cindy");
  await page.goBack();
  await expect(page.getByRole("link", { name: /^Cindy/ })).toHaveCount(1);
});

test("today's workout leads back to Today after you edit or delete it", async ({
  page,
}) => {
  await page.goto("/");
  const card = page.getByRole("main").getByRole("heading", { level: 2 });
  await page.getByRole("link", { name: "Edit workout" }).click();
  await page.getByLabel("Name").fill("Mine today");
  await page.getByRole("button", { name: "Save" }).click();
  await expect(card.first()).toHaveText("Mine today");
  await expect(page).toHaveURL("/");
  await page.getByRole("link", { name: "Edit workout" }).click();
  await page.getByRole("button", { name: "Delete" }).click();
  await page.getByRole("button", { name: "Yes, delete it" }).click();
  await expect(page).toHaveURL("/");
  await expect(card.first()).not.toHaveText("Mine today");
});

testAccessibility("a remix", async (page) => {
  await page.goto("/workouts/cindy");
  await openChanges(page);
  await change(page, "On your knees");
  await page.getByRole("button", { name: "Done" }).click();
  await heading(page, "Cindy with push-ups on your knees");
});
