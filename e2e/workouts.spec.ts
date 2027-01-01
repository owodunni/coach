import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openChanges, startWorkout, unfoldFirstBlock } from "./actions.ts";
import { skip } from "./clockTime.ts";

async function chooseChange(page: Page, change: string): Promise<void> {
  await openChanges(page);
  await page.getByRole("button", { name: change }).first().click();
  await page.getByRole("button", { name: "Done" }).click();
  await expect(page.getByRole("dialog")).toBeHidden();
}

test("takes you through every block of a workout", async ({ page }) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-fives");
  await expect(page.getByRole("heading", { level: 2 })).toHaveText([
    "Jacks and squats",
    "Hinge practice",
    "Heavy deadlifts",
    "Burpee engine",
  ]);
  await startWorkout(page);
  await skip(page, 310_000);
  await page.getByRole("button", { name: "Next: Skill" }).click();
  await expect(page.getByText("Hip hinges")).toBeVisible();
  await page.getByRole("button", { name: "Pause" }).click();
  await page.getByRole("button", { name: "Next: Strength" }).click();
  await skip(page, 12_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  await expect(page.getByText("Round 1 of 5")).toBeVisible();
});

test("saves what you did of a block when you stop halfway, beside what was saved before", async ({
  page,
}) => {
  const blocksAndScores = (): Promise<unknown[]> =>
    page.evaluate(() =>
      (
        JSON.parse(localStorage.getItem("saved-results") ?? "[]") as {
          block: { id: string };
          score: unknown;
        }[]
      ).map(({ block, score }) => [block.id, score]),
    );
  const cindy = ["cindy", { type: "stoppedEarly", seconds: 90, rounds: 1 }];
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 40_000);
  await page.getByRole("button", { name: "Round done" }).click();
  await skip(page, 60_000);
  await page.getByRole("button", { name: "Stop" }).click();
  await expect.poll(blocksAndScores).toEqual([cindy]);

  await page.goto("/workouts/heavy-air");
  await startWorkout(page);
  await skip(page, 731_000);
  await expect
    .poll(blocksAndScores)
    .toEqual([["heavy-air", { type: "completed" }], cindy]);
});

test("shows your result in the history, the briefing and on the page of the block, also past midnight and after a restart", async ({
  page,
}) => {
  await page.clock.install({ time: new Date("2026-01-01T23:50:00") });
  await page.goto("/workouts/cindy");
  await expect(page.getByText("Your best")).toBeHidden();
  await startWorkout(page);
  await skip(page, 40_000);
  await page.getByRole("button", { name: "Round done" }).click();
  await skip(page, 1_200_000);
  await expect(page.getByText("1 round, Rx")).toBeVisible();

  await page.clock.setFixedTime(new Date("2026-01-02T12:00:00"));
  await page.goto("/");
  await expect(
    page
      .locator("section", {
        has: page.getByRole("heading", { name: "Yesterday" }),
      })
      .getByRole("link", { name: /^Cindy 1 round, Rx.*Done$/ }),
  ).toBeVisible();
  await page.goto("/workouts/cindy");
  await expect(
    page.getByText("Your best: 1 round, Rx, yesterday"),
  ).toBeVisible();
  await page.getByRole("link", { name: "Cindy", exact: true }).click();
  await expect(
    page.getByRole("listitem").filter({ hasText: "1 round, Rx" }),
  ).toContainText("Your best");
});

test("scales a block and ends with its score", async ({ page }) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-air");
  await expect(page.getByText("Rx as prescribed")).toBeVisible();
  await chooseChange(page, "Lighter");
  const rating = page.getByText("Scaled with changes");
  await expect(rating).toBeVisible();
  await expect(rating.getByRole("link", { name: "Scaled" })).toHaveAttribute(
    "href",
    "/wiki/scaled",
  );
  await expect(page.getByRole("link", { name: "Deadlifts" })).toContainText(
    "100/70 kg, lighter",
  );
  await page.getByRole("link", { name: "Toes-to-bar" }).click();
  await page.goBack();
  await expect(rating).toBeVisible();
  await startWorkout(page);
  await expect(page.getByText("Deadlifts, lighter")).toBeVisible();
  await skip(page, 731_000);
  await expect(page.getByText("Completed, Scaled")).toBeVisible();
});

test("swaps an exercise on its page, and back on the page of the easier one", async ({
  page,
}) => {
  await page.goto("/workouts/bar-and-rope");
  const prescribed = page.getByRole("link", { name: "Double-unders" });
  await prescribed.scrollIntoViewIfNeeded();
  await prescribed.click();
  await page.getByRole("button", { name: "Choose Single-unders (2×)" }).click();
  const swapped = page.getByRole("link", { name: /Single-unders.*instead of/ });
  await expect(swapped).toBeInViewport({ ratio: 1 });
  await swapped.click();
  await page.getByRole("button", { name: "Undo Single-unders (2×)" }).click();
  await expect(prescribed).toBeInViewport({ ratio: 1 });
  await page.getByRole("link", { name: "Today" }).click();
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeInViewport({ ratio: 1 });
});

test("a change on the page the app started on leads to the workout", async ({
  page,
}) => {
  await page.goto("/workouts/bar-and-rope/4/double-under");
  await page.getByRole("button", { name: "Choose Single-unders (2×)" }).click();
  await expect(page).toHaveURL("/workouts/own-1");
  await expect(
    page.getByRole("link", { name: /Single-unders.*instead of/ }),
  ).toBeVisible();
});

test("closes the changes when you leave the screen", async ({ page }) => {
  await page.goto("/workouts/cindy");
  await openChanges(page);
  await page.getByRole("dialog").getByRole("link", { name: "Rx" }).click();
  await expect(page.getByRole("heading", { name: "Rx" })).toBeVisible();
  await page.goBack();
  await expect(
    page.getByRole("heading", { name: "Cindy", level: 1 }),
  ).toBeVisible();
  await expect(page.getByRole("dialog")).toBeHidden();
});

test("its words are large enough to tap", async ({ page }) => {
  await page.goto("/workouts/heavy-fives");
  await unfoldFirstBlock(page);
  for (const name of ["Barbell", "AMRAP", "Jacks and squats", "Rx"]) {
    const word = page.getByRole("link", { name, exact: true }).first();
    await expect(word).toBeVisible();
    expect((await word.boundingBox())?.height).toBeGreaterThanOrEqual(44);
  }
});

test("scrolls every block above the way to the clock", async ({ page }) => {
  await page.goto("/workouts/heavy-fives");
  const last = page.getByRole("link", { name: "Walking lunges" });
  await page.getByRole("main").hover();
  await page.mouse.wheel(0, 5000);
  await expect(last).toBeInViewport({ ratio: 1 });
  await last.click();
  await expect(
    page.getByRole("heading", { name: "Walking lunges" }),
  ).toBeVisible();
});

test("searches the workouts, and keeps the search when you come back", async ({
  page,
}) => {
  await page.goto("/workouts");
  const list = page.getByRole("main").getByRole("listitem");
  const search = page.getByRole("searchbox", {
    name: "Search workouts and exercises",
  });
  await search.fill(" double-UNDER ");
  await expect(list.first()).toContainText("Annie");
  await expect(page.getByText("2 workouts")).toBeVisible();
  await page.getByRole("link", { name: "Annie" }).click();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(search).toHaveValue(" double-UNDER ");
  await expect(list).toHaveCount(2);
  await search.fill("xyz");
  await expect(page.getByRole("status")).toContainText("No workout matches");
});

testAccessibility("the list of workouts", async (page) => {
  await page.goto("/workouts");
});

testAccessibility("a workout", async (page) => {
  await page.goto("/workouts/heavy-fives");
});

testAccessibility("choosing a change", async (page) => {
  await page.goto("/workouts/heavy-air");
  await openChanges(page);
  await page.getByRole("dialog").waitFor();
});

testAccessibility("the score of a workout", async (page) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 1_300_000);
  await page.getByLabel("Extra reps").waitFor();
});

testAccessibility("the clock between two blocks", async (page) => {
  await page.clock.install();
  await page.goto("/workouts/heavy-fives");
  await startWorkout(page);
  await skip(page, 310_000);
  await page.getByRole("button", { name: "Next: Skill" }).waitFor();
});
