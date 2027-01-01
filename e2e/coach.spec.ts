import { expect, test, type Page } from "@playwright/test";
import { openFilters, startWorkout } from "./actions.ts";
import { skip } from "./clockTime.ts";

test("goes from the workout of the day to the clock and back", async ({
  page,
}) => {
  await page.goto("/");
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await startWorkout(page);
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  await expect(page.getByRole("navigation")).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(
    page.getByRole("button", { name: "Start workout" }),
  ).toBeVisible();
  await expect(page).toHaveURL("/");
});

test("the clock goes on while you look around, and waits in a bar above the tabs", async ({
  page,
}) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 70_000);
  await page.getByRole("button", { name: "Round done" }).click();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(
    page.getByRole("heading", { name: "Cindy", level: 1 }),
  ).toBeVisible();

  await page.getByRole("link", { name: "Exercises" }).click();
  const bar = page.getByRole("region", { name: "Clock" });
  await skip(page, 60_000);
  await expect(bar.getByRole("link")).toHaveText(
    /^Work5 Pull-ups, 10 Push-ups, 15 Air squats1[78]:\d\d$/,
  );
  await bar.getByRole("button", { name: "Pause" }).click();
  await expect(bar.getByRole("button", { name: "Resume" })).toBeVisible();
  const paused = await bar.getByRole("timer").innerText();
  await skip(page, 60_000);
  await expect(bar.getByRole("timer")).toHaveText(paused);
  await bar.getByRole("button", { name: "Resume" }).click();

  await bar.getByRole("link").click();
  await expect(page.getByText("Round 2")).toBeVisible();
  await expect(bar).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(page.getByRole("heading", { name: "Exercises" })).toBeVisible();
  await expect(bar).toBeHidden();
});

test("asks before another clock takes the place of the one you are in", async ({
  page,
}) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 20_000);
  await page.getByRole("button", { name: "Pause" }).click();
  await page.getByRole("button", { name: "Back" }).click();
  await page.getByRole("link", { name: "Timer" }).click();
  const start = page.getByRole("button", { name: "Start the clock" });
  const question = page.getByRole("dialog", { name: "Leave Cindy?" });

  await start.click();
  await expect(question).toBeVisible();
  await page.goBack();
  await expect(question).toBeHidden();
  await expect(page).toHaveURL("/timer");

  await start.click();
  await question.getByRole("button", { name: "Go back to it" }).click();
  await expect(page.getByText("Cindy")).toBeVisible();
  await expect(page.getByRole("button", { name: "Resume" })).toBeVisible();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(page).toHaveURL("/timer");

  await start.click();
  await question.getByRole("button", { name: "Start the new one" }).click();
  await expect(page.getByText("Cindy")).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(page).toHaveURL("/timer");
  await expect(page.getByRole("region", { name: "Clock" })).toBeHidden();
});

test("the tabs show where you are", async ({ page }) => {
  await page.goto("/exercises/thruster");
  const tabs = page.getByRole("navigation");
  const current = tabs.locator("[aria-current=page]");
  await expect(current).toHaveAccessibleName("Exercises");
  const highlight = await current.locator("> *").boundingBox();
  expect(highlight?.width).toBeGreaterThan(highlight?.height ?? Infinity);
  await tabs.getByRole("link", { name: "Timer" }).click();
  await expect(current).toHaveAccessibleName("Timer");
  for (const address of ["/library", "/wiki", "/wiki/round"]) {
    await page.goto(address);
    await expect(current).toHaveAccessibleName("Exercises");
  }
  await page.goto("/settings");
  await expect(page.getByRole("heading", { name: "Settings" })).toBeVisible();
  await expect(current).toHaveCount(0);
});

test("the tabs fill the screen behind the bars of the phone, and stay clear of them", async ({
  page,
}) => {
  const browser = await page.context().newCDPSession(page);
  await browser.send("Emulation.setSafeAreaInsetsOverride", {
    insets: { top: 40, bottom: 48, right: 30 },
  });
  await page.goto("/");
  const tabs = page.getByRole("navigation");
  const { width, height } = page.viewportSize() ?? { width: 0, height: 0 };
  const bar = await tabs.locator("..").boundingBox();
  expect((bar?.y ?? 0) + (bar?.height ?? 0)).toBe(height);
  expect(bar).toMatchObject({ x: 0, width });
  const links = await tabs.boundingBox();
  expect((links?.y ?? 0) + (links?.height ?? 0)).toBe(height - 48);
  expect(links).toMatchObject({ x: 0, width: width - 30 });
});

test("goes back to where you came from, and to the profile and the settings from anywhere", async ({
  page,
}) => {
  await page.goto("/workouts");
  await expect(
    page.getByRole("button", { name: "Back", exact: true }),
  ).toBeHidden();
  await page.getByRole("link", { name: "Cindy" }).click();
  await page.getByRole("link", { name: "Profile" }).click();
  await expect(page.getByRole("heading", { name: "Profile" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Profile" })).toBeHidden();
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(page.getByRole("heading", { name: "Settings" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Settings" })).toBeHidden();
  await page.getByRole("button", { name: "Back", exact: true }).click();
  await expect(page.getByRole("heading", { name: "Profile" })).toBeVisible();
  await page.getByRole("button", { name: "Back", exact: true }).click();
  await expect(
    page.getByRole("heading", { name: "Cindy", level: 1 }),
  ).toBeVisible();
  await page.getByRole("button", { name: "Back", exact: true }).click();
  await expect(page.getByRole("heading", { name: "Workouts" })).toBeVisible();
});

for (const { address, open, name } of [
  { address: "/", open: "Filters", name: "Workout of the day" },
  { address: "/", open: "Change", name: "Workout of the day" },
  { address: "/workouts", open: "Filters", name: "Workouts" },
  { address: "/library", open: "Filters", name: "Exercises" },
  { address: "/workouts/cindy", open: "Change", name: "Cindy" },
]) {
  test(`going back closes “${open}” on ${address}, then leaves`, async ({
    page,
  }) => {
    await page.goto("/timer");
    await page.goto(address);
    const sheet = page.getByRole("dialog");
    const title = page.getByRole("heading", { level: 1, name });
    await page.getByRole("button", { name: open, exact: true }).click();
    await expect(sheet).toBeVisible();
    await page.goBack();
    await expect(sheet).toBeHidden();
    await expect(title).toBeVisible();

    await page.getByRole("button", { name: open, exact: true }).click();
    await sheet.getByRole("button", { name: /^(Show|Done)/ }).click();
    await expect(sheet).toBeHidden();
    await expect(title).toBeVisible();
    await page.goBack();
    await expect(page.getByRole("heading", { name: "Timer" })).toBeVisible();
  });
}

test("a sheet does not open by itself after a reload", async ({ page }) => {
  await page.goto("/");
  await openFilters(page);
  await expect(page.getByRole("dialog")).toBeVisible();
  await page.reload();
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(page).toHaveURL("/");
});

for (const { address, next } of [
  { address: "/", next: "Start workout" },
  { address: "/workouts/heavy-fives", next: "Start workout" },
  { address: "/timer", next: "Start the clock" },
]) {
  test(`${address} has “${next}” at the bottom of the screen`, async ({
    page,
  }) => {
    await page.goto(address);
    const button = page.getByRole("main").getByText(next, { exact: true });
    await expect(button).toBeInViewport({ ratio: 1 });
    const spaceBelow = await button.evaluate(
      (element) =>
        (document.querySelector("nav")?.getBoundingClientRect().top ??
          Infinity) - element.getBoundingClientRect().bottom,
    );
    expect(spaceBelow).toBeLessThan(20);
    expect(spaceBelow).toBeGreaterThanOrEqual(0);
  });
}

for (const { address, links } of [
  {
    address: "/",
    links: { "Workout of the day": "workout-of-the-day" },
  },
  { address: "/workouts", links: { Workouts: "workout" } },
  {
    address: "/workouts/heavy-fives",
    links: {
      AMRAP: "amrap",
      Strength: "strength",
      Metcon: "metcon",
      Barbell: "equipment",
      Rx: "rx",
    },
  },
  {
    address: "/workouts/core-forty",
    links: { "10 × 0:40 work, 0:20 rest": "intervals" },
  },
  { address: "/workouts/cindy", links: { Rx: "rx" } },
  { address: "/blocks/jacks-and-squats", links: { "Warm-up": "warm-up" } },
  { address: "/blocks/hinge-practice", links: { Skill: "skill-block" } },
  { address: "/blocks/cindy", links: { rounds: "round" } },
  { address: "/workouts/quick-pair", links: { "With a partner": "company" } },
  { address: "/library", links: { Exercises: "exercise" } },
  {
    address: "/exercises/toes-to-bar",
    links: {
      Equipment: "equipment",
      "Skills to practise first": "skill",
      "Make it easier": "scaling",
      "Do this instead": "substitute",
      "Workouts with it": "workout",
    },
  },
  {
    address: "/timer",
    links: { Timer: "timer", Format: "format", AMRAP: "amrap" },
  },
  { address: "/settings", links: { workouts: "workout" } },
]) {
  test(`${address} links its words to the wiki`, async ({ page }) => {
    await page.goto(address);
    for (const [name, article] of Object.entries(links))
      await expect(
        page.getByRole("main").getByRole("link", { name, exact: true }).first(),
      ).toHaveAttribute("href", `/wiki/${article}`);
  });
}

for (const address of ["/", "/workouts"]) {
  test(`the filters on ${address} link their words to the wiki`, async ({
    page,
  }) => {
    await page.goto(address);
    await openFilters(page);
    for (const [name, article] of Object.entries({
      "Minutes you have": "filter",
      "Equipment you have": "equipment",
      "Who is training": "company",
    }))
      await expect(
        page.getByRole("dialog").getByRole("link", { name, exact: true }),
      ).toHaveAttribute("href", `/wiki/${article}`);
  });
}

test("keeps your score while you read about it in the wiki", async ({
  page,
}) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 60_000);
  await expect(page.getByRole("link")).toHaveCount(0);
  await page.getByRole("button", { name: "Round done" }).click();
  await skip(page, 1_200_000);
  await page.getByLabel("Extra reps").fill("12");
  await page.getByRole("link", { name: "Rx" }).click();
  await expect(page.getByRole("heading", { name: "Rx" })).toBeVisible();
  const bar = page.getByRole("region", { name: "Clock" });
  await bar.getByRole("link", { name: "Well done!" }).click();
  await expect(page.getByText("1 round + 12, Rx")).toBeVisible();
  await expect(page.getByLabel("Extra reps")).toHaveValue("12");
  await page.getByRole("button", { name: "Done" }).click();
  await expect(page.getByRole("heading", { name: "Rx" })).toBeVisible();
  await expect(bar).toBeHidden();
});

/** The library that comes with the app is too short to be drawn in parts. */
async function saveLongLibrary(page: Page): Promise<void> {
  await page.addInitScript(() => {
    const items = <T>(kind: string, more: (number: number) => T): T[] =>
      Array.from({ length: 120 }, (_, index) => ({
        id: `${kind.toLowerCase()}-${String(index + 1)}`,
        name: `${kind} ${String(index + 1).padStart(3, "0")}`,
        retired: false,
        video: null,
        sources: [],
        ...more(index + 1),
      }));
    const library = {
      exercises: items("Exercise", () => ({
        equipment: [],
        summary: "",
        steps: [],
        skills: [],
        scalings: [],
        substitutes: [],
      })),
      blocks: items("Block", (number) => ({
        kind: number <= 50 ? "warmUp" : "metcon",
        company: "solo",
        prescription: {
          format: { type: "amrap", seconds: 300 },
          rounds: [
            [
              {
                target: { type: "reps", count: 10 },
                load: null,
                exercise: "exercise-1",
                note: null,
              },
            ],
          ],
        },
        goal: null,
        pairings: [],
      })),
      workouts: items("Workout", () => ({ blocks: ["block-120"] })),
    };
    localStorage.setItem(
      "saved-library",
      JSON.stringify({ from: location.origin, library }),
    );
  });
}

for (const { address, last } of [
  { address: "/workouts", last: "Workout 120" },
  // The warm-ups fill the first part exactly, so the metcons need the next one.
  { address: "/blocks", last: "Block 120" },
  { address: "/library", last: "Exercise 120" },
]) {
  test(`draws all of ${address} as you scroll, and comes back to where you were`, async ({
    page,
  }) => {
    await saveLongLibrary(page);
    await page.goto(address);
    const row = page.getByRole("link", { name: last });
    await expect(
      page.getByRole("main").getByRole("link").first(),
    ).toBeVisible();
    await expect(row).toBeHidden();
    await page.getByRole("main").hover();
    await expect(async () => {
      // Less than a screen, so that it cannot jump over the row.
      await page.mouse.wheel(0, 600);
      await expect(row).toBeInViewport({ timeout: 100 });
    }).toPass({ intervals: [0] });
    await row.click();
    await expect(page.getByRole("heading", { name: last })).toBeVisible();
    await page.goBack();
    await expect(row).toBeInViewport();
  });
}

for (const { address, search } of [
  { address: "/workouts", search: "Workout 0" },
  { address: "/blocks", search: "Block 0" },
  { address: "/library", search: "Exercise 0" },
]) {
  test(`the search of ${address} stays in the bar, beside its icons, and shows what it finds from the start`, async ({
    page,
  }) => {
    await saveLongLibrary(page);
    await page.goto(address);
    const field = page.getByRole("searchbox");
    const screen = page.locator("#screen");
    await expect(field).toBeVisible();
    const wide = (await field.boundingBox())?.width ?? 0;
    await screen.evaluate((element) => {
      element.scrollTo(0, 2000);
    });
    const profile = page.getByRole("link", { name: "Profile" });
    const icon = (await profile.boundingBox()) ?? { x: 0, y: 0, height: 0 };
    await expect
      .poll(async () => (await field.boundingBox())?.y)
      .toBeCloseTo(icon.y, 0);
    const box = (await field.boundingBox()) ?? { x: 0, y: 0, width: 999 };
    expect(box.x + box.width).toBeLessThanOrEqual(icon.x);
    expect(box.width).toBeLessThan(wide);

    await field.tap();
    await page.keyboard.type(search);
    await expect(
      page.getByRole("main").getByRole("link", { name: `${search}01` }),
    ).toBeInViewport({ ratio: 1 });
    expect((await field.boundingBox())?.y).toBeCloseTo(box.y, 0);
  });
}
