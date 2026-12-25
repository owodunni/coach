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
