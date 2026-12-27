import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { answerWithLibrary, offered, openChanges } from "./actions.ts";

test("does not save over what it cannot read", async ({ page }) => {
  await page.addInitScript(() => {
    localStorage.setItem("saved-own", "{broken");
  });
  await page.goto("/workouts/cindy");
  await openChanges(page);
  await page.getByRole("button", { name: "On your knees" }).first().click();
  await expect(
    page.getByText("What you saved before cannot be read"),
  ).toBeVisible();
  expect(await page.evaluate(() => localStorage.getItem("saved-own"))).toBe(
    "{broken",
  );
});

test("downloads the library, and still has it without a network", async ({
  page,
}) => {
  await answerWithLibrary(page);
  await page.goto("/workouts");
  await expect(page.getByRole("link", { name: "Downloaded" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Fran" })).toHaveCount(0);
  await page.route("**/v1/changes?*", (route) => route.abort());
  await page.reload();
  await expect(page.getByRole("link", { name: "Downloaded" })).toBeVisible();

  let asked = "";
  await page.route("**/v1/changes?*", (route) => {
    asked = new URL(route.request().url()).search;
    return route.fulfill({
      json: {
        series: "a",
        since: 4,
        next: 5,
        more: false,
        changes: [
          offered("workouts", "downloaded", 1, {
            name: "Renamed",
            blocks: ["squats"],
          }),
        ],
      },
    });
  });
  await page.reload();
  await expect(page.getByRole("link", { name: "Renamed" })).toBeVisible();
  expect(asked).toBe("?series=a&since=4");
});

testAccessibility("the list of blocks", async (page) => {
  await page.goto("/blocks");
});

testAccessibility("a block", async (page) => {
  await page.goto("/blocks/heavy-deadlifts");
});
