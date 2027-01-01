import { expect, type Locator, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openFilters, skipExplanations, unfoldFirstBlock } from "./actions.ts";

test.beforeEach(async ({ page }) => {
  await skipExplanations(page);
  await page.route("https://www.youtube-nocookie.com/**", (route) =>
    route.fulfill({
      contentType: "text/html",
      body: '<!doctype html><html lang="en"><title>Player</title><p>Player</p></html>',
    }),
  );
});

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

test("what you avoid is not in the workout of the day until you take that back, and Today leads to it when nothing fits", async ({
  page,
}) => {
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "≤15", exact: true }).click();
  await page.getByRole("button", { name: "Show 1 workout" }).click();
  const quickPair = page.getByRole("heading", { name: "Quick pair", level: 2 });
  await expect(quickPair).toBeVisible();
  await page.goto("/exercises/burpee");
  const avoid = page.getByRole("button", { name: "Avoid: Burpees" });
  const star = page.getByRole("button", { name: "Favourite: Burpees" });
  await avoid.click();
  await expect(avoid).toHaveAttribute("aria-pressed", "true");
  await expect(avoid).toBeFocused();
  await star.press("Enter");
  await expect(page.getByText(/^You cannot star what you avoid/)).toBeVisible();
  await expect(avoid).toHaveAttribute("aria-pressed", "true");

  const tabs = page.getByRole("navigation");
  await tabs.getByRole("link", { name: "Exercises" }).click();
  await page.getByRole("searchbox").fill("squat");
  await page.getByRole("button", { name: "Core" }).click();
  await tabs.getByRole("link", { name: "Today" }).click();
  await expect(page.getByText(/^No workout fits/)).toBeVisible();
  await page.getByRole("button", { name: "Show exercises you avoid" }).click();
  const chip = page.getByRole("button", { name: "Avoided", exact: true });
  await expect(chip).toHaveAttribute("aria-pressed", "true");
  await expect(chip).toBeInViewport({ ratio: 1 });
  await expect(page.getByRole("searchbox")).toHaveValue("");
  const avoided = page.getByRole("main").getByRole("listitem");
  await expect(avoided).toHaveCount(1);
  await avoid.click();
  await expect(page.getByText(/^You avoid no exercise yet/)).toBeVisible();
  await tabs.getByRole("link", { name: "Today" }).click();
  await expect(quickPair).toBeVisible();

  for (const kind of ["blocks", "workouts"]) {
    await page.goto(`/${kind}/quick-pair`);
    await page.getByRole("button", { name: "Avoid: Quick pair" }).click();
  }
  for (const kind of ["blocks", "workouts"]) {
    await tabs.getByRole("link", { name: "Today" }).click();
    await page.getByRole("button", { name: `Show ${kind} you avoid` }).click();
    await expect(
      page.getByRole("button", { name: "Avoid: Quick pair" }),
    ).toBeVisible();
    await expect(page).toHaveURL(new RegExp(`/${kind}$`));
  }
});

test("today's workout stays when you star another exercise, and once you did it also when you avoid what it has", async ({
  page,
}) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const main = page.getByRole("main");
  const workout = main.getByRole("heading", { level: 2 }).first();
  const own = (await workout.textContent()) ?? "";
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(workout).not.toHaveText(own);
  const shown = (await workout.textContent()) ?? "";
  const tab = (name: string): Promise<void> =>
    page.getByRole("navigation").getByRole("link", { name }).click();

  await tab("Exercises");
  await page.getByRole("button", { name: "Favourite: Deadlifts" }).click();
  await tab("Today");
  await expect(workout).toHaveText(shown);

  await page.evaluate(() => {
    const [today] = JSON.parse(
      localStorage.getItem("saved-history") ?? "[]",
    ) as [{ recommended: unknown; done: unknown[] }];
    localStorage.setItem(
      "saved-history",
      JSON.stringify([{ ...today, done: [today.recommended] }]),
    );
  });
  await page.reload();
  await tab("Exercises");
  await main.getByRole("link", { name: /^Burpees/ }).click();
  await page.getByRole("button", { name: "Avoid: Burpees" }).click();
  await tab("Today");
  await expect(workout).toHaveText(shown);
  await expect(main.getByRole("link", { name: "Burpees" })).toBeVisible();
  await page.getByRole("button", { name: "Avoid: Burpees" }).click();
  await expect(
    page.getByRole("button", { name: "Favourite: Burpees" }),
  ).toBeVisible();
  await expect(workout).toHaveText(shown);
  await page.getByRole("button", { name: "Another workout" }).click();
  await expect(workout).not.toHaveText(shown);
});

test("another warm-up takes the place of one you avoid, and the lists of blocks and workouts show what you chose", async ({
  page,
}) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const main = page.getByRole("main");
  const names = main.getByRole("heading", { level: 2 });
  const blocks = main.getByRole("heading", { level: 3 });
  const workout = (await names.first().textContent()) ?? "";
  const [warmUp = "", ...others] = await blocks.allTextContents();
  await unfoldFirstBlock(page);
  await blocks.first().getByRole("link").click();
  await page
    .getByRole("button", { name: `Avoid: ${warmUp}`, exact: true })
    .click();
  const tab = (name: string): Promise<void> =>
    page.getByRole("navigation").getByRole("link", { name }).click();
  await tab("Today");
  await expect(names.first()).toHaveText(workout);
  await expect(blocks.first()).not.toHaveText(warmUp);
  expect((await blocks.allTextContents()).slice(1)).toEqual(others);

  await page.reload();
  await tab("Workouts");
  await page.getByRole("button", { name: "Favourite: Fran" }).click();
  const rows = main.getByRole("listitem");
  await expect(rows.filter({ hasText: "Fran" })).toHaveCount(2);
  await page.getByRole("button", { name: "Favourites", exact: true }).click();
  await expect(rows.filter({ hasText: "Fran" })).toHaveCount(1);
  await page.getByRole("button", { name: "Favourite: Fran" }).click();
  await expect(page.getByText(/^You have no favourites yet/)).toBeVisible();
  await main.getByRole("link", { name: "All blocks" }).click();
  // The list of workouts has a chip with that name too.
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("Blocks");
  await page.getByRole("button", { name: "Avoided", exact: true }).click();
  await expect(rows).toHaveCount(1);
  await expect(rows).toContainText(warmUp);
});

test("a toast undoes the last tap in a list, and has a time of its own", async ({
  page,
}) => {
  const names = ["Burpees", "Deadlifts"];
  await page.goto("/exercises");
  const star = (name: string): Locator =>
    page.getByRole("button", { name: `Favourite: ${name}`, exact: true });
  const undo = page.getByRole("button", { name: "Undo" });
  for (const name of names) await star(name).click();
  await page.getByRole("button", { name: "Favourites", exact: true }).click();
  const rows = page.getByRole("main").getByRole("listitem");
  await expect(rows).toHaveCount(2);

  await star("Burpees").click();
  await expect(page.getByText("Burpees removed from favourites")).toBeVisible();
  const passTime = (milliseconds: number): Promise<void> =>
    page.evaluate((passed) => {
      for (const animation of document.getAnimations())
        // Those that follow the scrolling have no time in milliseconds.
        if (typeof animation.currentTime === "number")
          animation.currentTime += passed;
    }, milliseconds);
  await passTime(4000);
  await star("Deadlifts").click();
  await expect(
    page.getByText("Deadlifts removed from favourites"),
  ).toBeVisible();
  await expect(page.getByText(/^Burpees removed/)).toBeHidden();
  await passTime(4000);
  await undo.click();
  await expect(undo).toBeHidden();
  await page.reload();
  await expect(star("Deadlifts")).toHaveCount(2);
  await star("Burpees").click();
  await expect(star("Burpees")).toHaveCount(2);
  await expect(undo).toBeHidden();
  await page.getByRole("button", { name: "Favourites", exact: true }).click();
  await expect(rows).toHaveCount(2);
  await star("Burpees").click();
  await expect(undo).toBeVisible();
  await passTime(5000);
  await expect(undo).toBeHidden();
});

test("a row stays under your finger when you star it, and a double tap on the only favourite can be undone", async ({
  page,
}) => {
  await page.goto("/exercises");
  const main = page.getByRole("main");
  const starred = main.locator(
    '[aria-pressed="true"][aria-label^="Favourite"]',
  );
  const starInList = (name: string): Locator =>
    page
      .getByRole("button", { name: `Favourite: ${name}`, exact: true })
      .last();
  const topOf = async (star: Locator): Promise<number> =>
    (await star.boundingBox())?.y ?? NaN;
  /** For a moment after a tap, the list ignores the next. */
  const placeToTap = async (star: Locator): Promise<number> => {
    await star.click({ trial: true });
    return topOf(star);
  };
  const isOnTop = main
    .getByRole("heading", { name: "Favourites" })
    .locator("xpath=following-sibling::*")
    .getByRole("listitem");

  for (const [index, name] of ["Burpees", "Deadlifts"].entries()) {
    const star = starInList(name);
    const place = await placeToTap(star);
    await star.click();
    await expect(isOnTop).toHaveCount(index + 1);
    expect(await topOf(star)).toBeCloseTo(place, 0);
  }
  const deadlifts = starInList("Deadlifts");
  const place = await placeToTap(deadlifts);
  await deadlifts.click();
  await expect(isOnTop).toHaveCount(1);
  expect(await topOf(deadlifts)).toBeCloseTo(place, 0);

  const onlyFavourite = isOnTop.getByRole("button");
  await onlyFavourite.click({ trial: true });
  const middle = await onlyFavourite.evaluate((star) => {
    const { x, y, width, height } = star.getBoundingClientRect();
    return { x: x + width / 2, y: y + height / 2 };
  });
  await page.mouse.click(middle.x, middle.y);
  await expect(starred).toHaveCount(0);
  await page.mouse.click(middle.x, middle.y);
  await page.getByRole("button", { name: "Undo" }).click();
  await expect(isOnTop).toHaveText(/^Burpees/);
  await expect(starred).toHaveCount(2);

  await page.getByRole("button", { name: "Lower legs", exact: true }).click();
  const starInShortList = main.getByRole("listitem").last().getByRole("button");
  const placeInShortList = await placeToTap(starInShortList);
  await starInShortList.click();
  await expect(isOnTop).not.toHaveCount(0);
  expect(await topOf(starInShortList)).toBeCloseTo(placeInShortList, 0);
});
