import { expect, type Page, test } from "@playwright/test";
import {
  answerWithLibrary,
  openChanges,
  startWorkout,
  swipe,
  swipeAway,
  unfoldFirstBlock,
} from "./actions.ts";
import { skip } from "./clockTime.ts";

async function change(page: Page, label: string): Promise<void> {
  await page
    .getByRole("dialog")
    .getByRole("button", { name: label, exact: true })
    .first()
    .click();
}

async function expectHeading(page: Page, name: string): Promise<void> {
  await expect(
    page.getByRole("heading", { name, exact: true, level: 1 }),
  ).toBeVisible();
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
  await expectHeading(
    page,
    "Cindy with push-ups on your knees and air squats to a bench or plyo box",
  );
  await expect(page).toHaveURL("/workouts/own-1");
  await page.reload();
  await expect(page.getByText("Scaled with changes")).toBeVisible();

  await page
    .getByRole("paragraph")
    .getByRole("link", { name: "Cindy", exact: true })
    .click();
  await expect(page.getByText("Rx as prescribed")).toBeVisible();
  await page.goBack();
  await expect(page).toHaveURL("/workouts/own-1");
  await page.goBack();
  await expectHeading(page, "Workouts");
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
  await expectHeading(page, "Cindy with push-ups on your knees");
  await page.getByRole("button", { name: "Do Push-ups as prescribed" }).click();
  await expectHeading(page, "Cindy");
  await expect(page).toHaveURL("/workouts/cindy");
  await page.goBack();
  await expect(page.getByRole("link", { name: /^Cindy/ })).toHaveCount(1);
});

test("the same change again leads to the remix that you have", async ({
  page,
}) => {
  for (const time of ["first", "again"]) {
    await test.step(time, async () => {
      await page.goto("/workouts/cindy");
      await openChanges(page);
      await change(page, "On your knees");
      await page.getByRole("button", { name: "Done" }).click();
      await expectHeading(page, "Cindy with push-ups on your knees");
      await expect(page).toHaveURL("/workouts/own-1");
    });
  }
});

test("the same exercise chosen again leaves one remix, also after a restart", async ({
  page,
}) => {
  const remixes = page.getByRole("link", { name: /^Cindy with/ });
  for (const time of ["first", "again"]) {
    await test.step(time, async () => {
      await page.goto("/workouts/cindy");
      await page.getByRole("link", { name: /Push-ups$/ }).click();
      await chooseAnother(page);
      await page.goto("/workouts");
      await expect(remixes).toHaveCount(1);
    });
  }
});

test("asks about the clock before the same change again leads to the remix that you have", async ({
  page,
}) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await openChanges(page);
  await change(page, "On your knees");
  await page.goto("/timer");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 20_000);
  await page.getByRole("button", { name: "Back" }).click();
  await page.getByRole("link", { name: "Workouts" }).click();
  const remixes = page.getByRole("link", { name: /^Cindy with/ });
  await page.getByRole("link", { name: /^Cindy(?! with)/ }).click();
  await page.setViewportSize({ width: 1280, height: 800 });

  await openChanges(page);
  await change(page, "On your knees");
  await startWorkout(page);
  await page
    .getByRole("dialog", { name: "Leave the timer?" })
    .getByRole("button", { name: "Start the new one" })
    .click();
  await expect(page).toHaveURL("/clock");
  await expect(
    page.getByText("Cindy with push-ups on your knees"),
  ).toBeVisible();
  await page.goBack();
  await expect(page).toHaveURL("/workouts/own-1");
  await page.goBack();
  await expect(remixes).toHaveCount(1);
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

async function openExerciseOfToday(page: Page): Promise<void> {
  await answerWithLibrary(page);
  await page.goto("/workouts");
  await expect(page.getByRole("link", { name: "Downloaded" })).toBeVisible();
  // A download counts from the day after.
  await page.clock.setFixedTime(Date.now() + 24 * 60 * 60 * 1000);
  await page.goto("/");
  await page.getByRole("link", { name: /^5 (Squats|Lunges)/ }).click();
}

async function chooseAnother(page: Page): Promise<void> {
  await page
    .getByRole("button", { name: /^Choose/ })
    .last()
    .click();
  await expect(
    page.getByRole("button", { name: /as prescribed$/ }),
  ).toBeVisible();
}

test("another exercise chosen from Today leads back to Today", async ({
  page,
}) => {
  await openExerciseOfToday(page);
  await chooseAnother(page);
  await expect(page).toHaveURL("/");
});

test("another exercise chosen after a restart leads back to Today", async ({
  page,
}) => {
  await openExerciseOfToday(page);
  await expect(page.getByText("Do this instead")).toBeVisible();
  await page.reload();
  await chooseAnother(page);
  await expect(page).toHaveURL("/");
});

test("a substitute chosen on its own page leads back to Today", async ({
  page,
}) => {
  await openExerciseOfToday(page);
  await page.getByRole("link", { name: /^About/ }).click();
  await expect(page.getByText(/^Instead of/)).toBeVisible();
  await chooseAnother(page);
  await expect(page).toHaveURL("/");
});

test("blocks you add to today's workout and remove again are still so after a restart", async ({
  page,
}) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const main = page.getByRole("main");
  const title = main.getByRole("heading", { level: 2 });
  const blocks = main.getByRole("heading", { level: 3 });
  const original = await title.innerText();
  const [warmUp = "", ...others] = await blocks.allInnerTexts();
  await expect(main.getByText("Warm-up", { exact: true })).toBeVisible();

  await page.getByRole("link", { name: "Add a block" }).click();
  await page.getByRole("link", { name: "Hinge practice" }).click();
  await page.getByRole("button", { name: "Add to today's workout" }).click();
  await expect(page).toHaveURL("/");
  await expect(page.getByRole("link", { name: "Add a block" })).toBeVisible();
  await expect(title).toHaveText(/ Hinge practice$/);

  await swipeAway(page, blocks.getByText(warmUp));
  await expect(blocks.getByText(warmUp)).toBeHidden();
  await swipeAway(page, blocks.getByText("Hinge practice"));
  await expect(title).toHaveText(original);
  await page.reload();
  await expect(title).toHaveText(original);
  await expect(main.getByText("Warm-up", { exact: true })).toBeHidden();
  expect(others.length).toBeGreaterThan(0);
});

test("adding the warm-up of today again makes no remix", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const main = page.getByRole("main");
  const warmUp = await main
    .getByRole("heading", { level: 3 })
    .first()
    .innerText();
  await swipeAway(page, main.getByRole("heading", { name: warmUp }));
  await expect(main.getByText("Warm-up", { exact: true })).toBeHidden();
  await page.goto("/blocks");
  await page.getByRole("link", { name: warmUp }).click();
  await page.getByRole("button", { name: "Add to today's workout" }).click();
  await expect(page).toHaveURL("/");
  await expect(page.getByRole("link", { name: "Add a block" })).toBeVisible();
  await expect(main.getByText("Warm-up", { exact: true })).toBeVisible();
  await expect(main.getByText("Remix of")).toBeHidden();
});

test("a removed block can be put back, and the warm-up of today swapped, without a remix", async ({
  page,
}) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const main = page.getByRole("main");
  const blocks = main.getByRole("heading", { level: 3 });
  await expect(blocks.first()).toBeVisible();
  const before = await blocks.allInnerTexts();
  await swipeAway(page, blocks.first());
  await expect(blocks).toHaveCount(before.length - 1);
  await page.getByRole("button", { name: "Undo" }).click();
  await expect(blocks).toHaveText(before);

  await swipeAway(page, blocks.first());
  await expect(blocks).toHaveCount(before.length - 1);
  await page.reload();
  await page.getByRole("link", { name: "Add a block" }).click();
  await page.getByRole("link", { name: before[0] ?? "" }).click();
  await page.getByRole("button", { name: "Add to today's workout" }).click();
  await expect(blocks).toHaveText(before);

  await unfoldFirstBlock(page);
  await page.getByRole("button", { name: "Another warm-up" }).click();
  await expect(blocks.first()).not.toHaveText(before[0] ?? "");
  const swapped = await blocks.allInnerTexts();
  expect(swapped.slice(1)).toEqual(before.slice(1));
  await expect(main.getByText("Remix of")).toBeHidden();
  await page.reload();
  await expect(blocks).toHaveText(swapped);
});

test("a removed warm-up leaves a way to add one", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await page.goto("/");
  const addBlock = page.getByRole("link", { name: "Add a block" });
  await swipeAway(page, page.getByRole("heading", { level: 3 }).first());
  await expect(
    page.getByRole("button", { name: "Add a warm-up" }),
  ).toBeVisible();
  await expect(page).toHaveURL("/");

  await page.getByRole("button", { name: "Add a warm-up" }).click();
  await expect(page).toHaveURL("/blocks");
  await expect(
    page.getByRole("heading", { name: "Warm-up", exact: true }),
  ).toBeVisible();
  await expect(
    page.getByRole("heading", { name: "Metcon", exact: true }),
  ).toBeHidden();
  await page.goBack();
  await addBlock.click();
  await expect(
    page.getByRole("heading", { name: "Metcon", exact: true }),
  ).toBeVisible();
});

test("a swipe to the side removes a block, but not a short one or one that scrolls", async ({
  page,
}) => {
  await page.goto("/workouts/heavy-fives");
  const blocks = page.getByRole("main").getByRole("heading", { level: 2 });
  const skill = page.getByText("Hinge practice", { exact: true });
  await expect(skill).toBeVisible();
  const before = await blocks.allInnerTexts();

  await swipe(page, skill, { distance: 60, seconds: 1, isSideways: true });
  await swipe(page, skill, { distance: -40, seconds: 1 });
  await expect(page.locator("swipe-away[style*=transform]")).toHaveCount(0);
  await expect(blocks).toHaveText(before);

  await swipeAway(page, skill);
  await expect(skill).toBeHidden();
  await expect(blocks).toHaveCount(before.length - 1);
  await page.getByRole("button", { name: "Undo" }).click();
  await expect(blocks).toHaveText(before);
});

test("a touch on a block that is being swiped away removes no other", async ({
  page,
}) => {
  await page.goto("/workouts/heavy-fives");
  const blocks = page.getByRole("main").getByRole("heading", { level: 2 });
  await swipeAway(page, blocks.first());
  await expect(page).toHaveURL("/workouts/own-1");
  await expect(blocks).toHaveCount(3);

  await page
    .locator("swipe-away")
    .first()
    .evaluate(async (card) => {
      const touch = (type: string, clientX: number): boolean =>
        card.dispatchEvent(
          new PointerEvent(type, { isPrimary: true, clientX }),
        );
      touch("pointerdown", 0);
      touch("pointermove", 300);
      touch("pointerup", 300);
      await new Promise((resolve) => {
        setTimeout(resolve, 50);
      });
      touch("pointerdown", 300);
      touch("pointerup", 300);
      await new Promise((resolve) => {
        setTimeout(resolve, 500);
      });
    });
  await expect(blocks).toHaveCount(2);
});

test("only a large screen shows the cross of a block, and a double click on it presses nothing below", async ({
  page,
}) => {
  await page.goto("/");
  const cross = page.getByRole("button", { name: /^Remove / }).first();
  await expect(cross).toBeAttached();
  await expect(cross).not.toBeInViewport({ ratio: 0.5 });

  await page.setViewportSize({ width: 1000, height: 800 });
  await expect(cross).toBeInViewport({ ratio: 1 });
  await cross.dblclick({ delay: 50 });
  await expect(
    page.getByRole("button", { name: "Add a warm-up" }),
  ).toBeVisible();
  await expect(page).toHaveURL("/");
});

test("undoing the removal of a block leaves no remix behind", async ({
  page,
}) => {
  await page.goto("/workouts/heavy-fives");
  const blocks = page.getByRole("main").getByRole("heading", { level: 2 });
  await expect(blocks.first()).toBeVisible();
  const before = await blocks.allInnerTexts();
  await swipeAway(page, blocks.first());
  await expect(page).toHaveURL("/workouts/own-1");
  await page.getByRole("button", { name: "Undo" }).click();
  await expect(page).toHaveURL("/workouts/heavy-fives");
  await expect(blocks).toHaveText(before);
  await page.goto("/workouts");
  await expect(page.getByRole("link", { name: /^Heavy fives/ })).toHaveCount(1);
});

test("changing your remix with today's warm-up back leads to its original, also from its exercise", async ({
  page,
}) => {
  await page.goto("/workouts/cindy");
  await openChanges(page);
  await change(page, "On your knees");
  await expect(page).toHaveURL(/own-1/);
  await page.evaluate(() => {
    const choices = JSON.parse(
      localStorage.getItem("saved-choices") ?? "{}",
    ) as object;
    localStorage.setItem(
      "saved-choices",
      JSON.stringify({ ...choices, changed: "squat-and-climb_own-1" }),
    );
  });
  await page.goto("/workouts/own-1");
  await page.getByRole("link", { name: "Air squats" }).click();
  await expectHeading(page, "Air squats");
  await page.getByRole("link", { name: "Today" }).click();
  await page.getByRole("button", { name: "Do Push-ups as prescribed" }).click();
  await expect(page.getByText("Remix of")).toBeHidden();
  await page.goBack();
  await expectHeading(page, "Air squats");
  await expect(page).toHaveURL(/squat-and-climb_cindy.*1/);
});

test("tapping anywhere on a substitute chooses it", async ({ page }) => {
  await page.goto("/workouts/bar-and-rope");
  await page.getByRole("link", { name: "Double-unders" }).click();
  await page.getByText("Single-unders (2×)", { exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "Bar and rope with single-unders" }),
  ).toBeVisible();
});

test("a remix that you delete is gone, and Today has its original again", async ({
  page,
}) => {
  await openExerciseOfToday(page);
  await chooseAnother(page);
  const remixed = page.getByRole("main").getByRole("heading", { level: 2 });
  await expect(remixed.first()).toHaveText(/ with /);
  await remixed.first().getByRole("link").click();
  await page.getByRole("button", { name: "Delete", exact: true }).click();
  await page.getByRole("button", { name: "Keep it" }).click();
  await page.getByRole("button", { name: "Delete", exact: true }).click();
  await page.getByRole("button", { name: "Yes, delete it" }).click();
  await expect(page).toHaveURL("/");
  await expect(
    page.getByRole("button", { name: /as prescribed$/ }),
  ).toHaveCount(0);
});
