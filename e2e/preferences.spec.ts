import { expect, type Locator, test } from "@playwright/test";
import { openFilters, unfoldGroup } from "./actions.ts";

test("the first star of an exercise, a block or a workout explains what it does, once for each", async ({
  page,
}) => {
  const star = (name: string): Locator =>
    page.getByRole("button", { name: `Favourite: ${name}`, exact: true });
  const explanation = page.getByRole("dialog");
  const isStarred = async (name: string): Promise<void> => {
    await expect(star(name).last()).toHaveAttribute("aria-pressed", "true");
  };

  await page.goto("/exercises");
  await star("Burpees").dblclick();
  await expect(explanation).toHaveAccessibleName("Star or avoid an exercise");
  await expect(explanation).toContainText("Workouts with Burpees");
  await isStarred("Burpees");
  // For a moment, it ignores a second tap.
  await page.getByRole("button", { name: "Got it" }).click({ trial: true });
  await page.mouse.click(200, 100);
  await expect(explanation).toBeHidden();
  await isStarred("Burpees");
  await star("Deadlifts").click();
  await isStarred("Deadlifts");
  await expect(explanation).toBeHidden();
  await page.reload();
  await star("Thrusters").click();
  await isStarred("Thrusters");
  await expect(explanation).toBeHidden();

  await page.goto("/blocks/fran");
  await page.getByRole("button", { name: "Avoid: Fran" }).click();
  await expect(explanation).toHaveAccessibleName("Star or avoid a block");
  await expect(explanation).toContainText("Workouts with Fran");
  await page.goBack();
  await expect(explanation).toBeHidden();

  await page.goto("/workouts/fran");
  await star("Fran").click();
  await expect(explanation).toHaveAccessibleName("Star or avoid a workout");
  await explanation.getByRole("link", { name: "Read more" }).click();
  await expect(
    page.getByRole("heading", { name: "Star or avoid a workout", level: 1 }),
  ).toBeVisible();
  await page.goBack();
  await expect(page).toHaveURL("/workouts/fran");
  await expect(explanation).toBeHidden();
  await isStarred("Fran");
});

test("the first star of equipment is explained over the filter, which stays as it was", async ({
  page,
}) => {
  await page.goto("/");
  await openFilters(page);
  await unfoldGroup(page, "Free weights");
  const filter = page.getByRole("dialog", { name: "Filters" });
  const explanation = page.getByRole("dialog", { name: "Star equipment" });
  const star = filter.getByRole("button", { name: "Favourite: Kettlebell" });
  await star.scrollIntoViewIfNeeded();
  const place = await star.boundingBox();
  const opened = page.url();
  await star.dblclick();
  await expect(explanation).toContainText("Workouts with Kettlebell");
  await page.goBack();
  await expect(explanation).toBeHidden();
  await expect(page).toHaveURL(opened);
  await expect(star).toHaveAttribute("aria-pressed", "true");
  await expect(
    filter.getByRole("checkbox", { name: "Kettlebell" }),
  ).toBeChecked();
  expect(await star.boundingBox()).toEqual(place);
});
