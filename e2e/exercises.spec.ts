import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";

test.beforeEach(({ page }) =>
  page.route("https://www.youtube-nocookie.com/**", (route) =>
    route.fulfill({
      contentType: "text/html",
      body: '<!doctype html><html lang="en"><title>Player</title><p>Player</p></html>',
    }),
  ),
);

testAccessibility("an exercise", async (page) => {
  await page.goto("/exercises/double-under");
});

test("goes back once from an exercise with a video to another with one", async ({
  page,
}) => {
  const player = page.frameLocator("iframe").getByText("Player");
  await page.goto("/exercises/double-under");
  await expect(player).toBeVisible();
  await page
    .getByRole("link", { name: /^Single-unders/ })
    .first()
    .click();
  await expect(page.getByTitle("Video of Single-unders")).toBeVisible();
  await expect(player).toBeVisible();
  await page.goBack();
  await expect(page.getByTitle("Video of Double-unders")).toBeVisible();
});

test("leads from a muscle in the drawing to its article, without loading the app again", async ({
  page,
}) => {
  await page.goto("/exercises/deadlift");
  let loads = 0;
  page.on("load", () => (loads += 1));
  // The middle of the shape is the gap between its two halves.
  await page
    .locator('[aria-hidden] a[href="/wiki/glutes"] path')
    .click({ position: { x: 14, y: 25 } });
  await expect(
    page.getByRole("heading", { name: "Glutes", exact: true }),
  ).toBeVisible();
  expect(loads).toBe(0);
});
