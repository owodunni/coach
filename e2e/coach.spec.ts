import AxeBuilder from "@axe-core/playwright";
import { expect, test, type Page } from "@playwright/test";
import { answerLibrary } from "./fakeBackend.ts";

async function open(page: Page, address = ""): Promise<void> {
  await answerLibrary(page);
  await page.goto(`./#/${address}`);
}

// Skips ahead without playing every tick in between, which is slow.
async function skip(page: Page, milliseconds: number): Promise<void> {
  await page.clock.runFor(200);
  await page.clock.fastForward(milliseconds);
  await page.clock.runFor(200);
}

// The pitch of every beep so far.
async function listen(page: Page): Promise<() => Promise<number[]>> {
  await page.addInitScript(() => {
    const beeps: number[] = [];
    Object.assign(window, { beeps });
    const prototype = AudioScheduledSourceNode.prototype;
    const start = Object.getOwnPropertyDescriptor(prototype, "start")
      ?.value as () => void;
    prototype.start = function (): void {
      if (this instanceof OscillatorNode) {
        beeps.push(this.frequency.value);
      }
      start.call(this);
    };
  });
  return () =>
    page.evaluate(() => (window as unknown as { beeps: number[] }).beeps);
}

test("goes from the workout of the day to the clock and back", async ({
  page,
}) => {
  await open(page);
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await page.getByRole("link", { name: "Start workout" }).click();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  await expect(page.getByRole("navigation")).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();
});

test("the filter decides which workout you get", async ({ page }) => {
  await page.clock.setFixedTime(new Date("2026-01-01T12:00:00"));
  await open(page);
  await page.getByText("Filters").click();
  await page.getByRole("button", { name: "With a partner" }).click();
  await page.getByRole("button", { name: "10 min", exact: true }).click();
  await expect(page.getByRole("heading", { name: "Quick pair" })).toBeVisible();
});

test("beeps through a workout and says when to rest", async ({ page }) => {
  await page.clock.install();
  const beeps = await listen(page);
  await open(page, "workouts/squat-tabata");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 4_000);
  await page.clock.runFor(6_500);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  await expect(page.getByText("8 rounds left")).toBeVisible();
  expect(await beeps()).toEqual([660, 660, 660, 660, 660, 1320]);
  await skip(page, 13_000);
  await page.clock.runFor(6_500);
  await expect(page.getByRole("heading", { name: "Rest" })).toBeVisible();
  expect((await beeps()).slice(6)).toEqual([660, 660, 660, 660, 660, 440]);
  await skip(page, 210_000);
  await expect(page.getByRole("heading", { name: "Well done!" })).toBeVisible();
});

test("fits the clock on a phone lying on its side", async ({ page }) => {
  await page.setViewportSize({ width: 740, height: 360 });
  await page.clock.install();
  await open(page, "workouts/living-room");
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 11_000);
  await expect(page.getByRole("timer")).toBeInViewport({ ratio: 1 });
  await expect(page.getByRole("button", { name: "Round done" })).toBeVisible();
  await expect(page.getByRole("button", { name: "Stop" })).toBeInViewport({
    ratio: 1,
  });
});

test("runs a timer you set yourself", async ({ page }) => {
  await page.clock.install();
  await open(page, "timer");
  await page.getByRole("button", { name: "EMOM" }).click();
  await page
    .getByRole("group", { name: "Minutes" })
    .getByRole("button", { name: "More" })
    .click();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 12_000);
  await expect(page.getByText("11 rounds left")).toBeVisible();
});

test("imports a workout from text", async ({ page }) => {
  await open(page, "workouts");
  await page.getByRole("link", { name: "Import a workout" }).click();
  await page
    .getByLabel("Paste the workout from your box")
    .fill("AMRAP 12\n10 burpees\n5 cartwheels");
  await expect(
    page.getByRole("heading", { name: "AMRAP 12:00" }),
  ).toBeVisible();
  await expect(page.getByText("5 cartwheels", { exact: true })).toBeVisible();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await expect(page.getByText("10 Burpees")).toBeVisible();
});

test("explains an exercise and links to videos", async ({ page }) => {
  await open(page, "exercises");
  await page.getByRole("link", { name: "Thrusters" }).click();
  await expect(page.getByText("Equipment: Barbell")).toBeVisible();
  await expect(page.getByRole("link", { name: "Find videos" })).toHaveAttribute(
    "href",
    /youtube\.com.*Thrusters/,
  );
});

test("says so when the workouts cannot be loaded, and tries again", async ({
  page,
}) => {
  await page.goto("./");
  await expect(page.getByRole("status")).toContainText("could not be loaded");
  await page.evaluate(() => {
    Object.assign(window, {
      __TAURI_INTERNALS__: {
        invoke: () => Promise.resolve({ exercises: [], workouts: [] }),
      },
    });
  });
  await page.getByRole("button", { name: "Try again" }).click();
  await expect(page.getByRole("status")).toContainText("No workout fits");
});

for (const colorScheme of ["light", "dark"] as const) {
  for (const address of [
    "",
    "workouts",
    "workouts/fran",
    "import",
    "exercises",
    "exercises/burpee",
    "timer",
  ]) {
    test(`#/${address} is accessible in ${colorScheme} mode`, async ({
      page,
    }) => {
      await page.emulateMedia({ colorScheme });
      await open(page, address);
      await expect(page.getByRole("heading", { level: 1 })).toBeVisible();
      const accessibility = await new AxeBuilder({ page }).analyze();
      expect(accessibility.violations).toEqual([]);
    });
  }

  test(`the clock is accessible in ${colorScheme} mode`, async ({ page }) => {
    await page.emulateMedia({ colorScheme });
    await page.clock.install();
    await open(page, "workouts/squat-tabata");
    await page.getByRole("button", { name: "Start the clock" }).click();
    for (const phase of ["Work", "Rest"]) {
      await skip(page, phase === "Work" ? 11_000 : 20_000);
      await expect(page.getByRole("heading", { name: phase })).toBeVisible();
      const accessibility = await new AxeBuilder({ page }).analyze();
      expect(accessibility.violations).toEqual([]);
    }
  });
}
