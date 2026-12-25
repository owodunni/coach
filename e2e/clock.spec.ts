import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { startWorkout } from "./actions.ts";
import { skip } from "./clockTime.ts";
import { saveLook } from "./look.ts";

async function recordBeepPitches(page: Page): Promise<() => Promise<number[]>> {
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

test("work and rest have the same colours in every theme", async ({ page }) => {
  await page.clock.install();
  await saveLook(page, { appearance: "light", theme: "orange" });
  await page.goto("/workouts/squat-tabata");
  await startWorkout(page);
  const screen = page.locator("body > :has(main)");
  await skip(page, 11_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  await expect(screen).toHaveCSS("background-color", "rgb(31, 107, 74)");
  await skip(page, 20_000);
  await expect(page.getByRole("heading", { name: "Rest" })).toBeVisible();
  await expect(screen).toHaveCSS("background-color", "rgb(29, 79, 145)");
});

test("fills the screen, also behind the bars of the phone", async ({
  page,
}) => {
  const browser = await page.context().newCDPSession(page);
  await browser.send("Emulation.setSafeAreaInsetsOverride", {
    insets: { top: 40, bottom: 48 },
  });
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await skip(page, 11_000);
  const clock = page.locator("body > :has(main)");
  const screen = page.viewportSize();
  expect(await clock.boundingBox()).toEqual({ x: 0, y: 0, ...screen });
  const last = await page.getByRole("button", { name: "Pause" }).boundingBox();
  expect((last?.y ?? 0) + (last?.height ?? 0)).toBeLessThanOrEqual(
    (screen?.height ?? 0) - 48,
  );
});

test("beeps through a workout and says when to rest", async ({ page }) => {
  await page.clock.install();
  const beeps = await recordBeepPitches(page);
  await page.goto("/workouts/squat-tabata");
  await startWorkout(page);
  await skip(page, 4_000);
  await page.clock.runFor(6_500);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  await expect(page.getByText("Round 1 of 8")).toBeVisible();
  expect(await beeps()).toEqual([660, 660, 660, 660, 660, 1320]);
  await skip(page, 13_000);
  await page.clock.runFor(6_500);
  await expect(page.getByRole("heading", { name: "Rest" })).toBeVisible();
  expect((await beeps()).slice(6)).toEqual([660, 660, 660, 440]);
  await skip(page, 210_000);
  await expect(page.getByRole("heading", { name: "Well done!" })).toBeVisible();
});

test("fits the clock on a phone lying on its side", async ({ page }) => {
  await page.setViewportSize({ width: 740, height: 360 });
  await page.clock.install();
  await page.goto("/workouts/living-room");
  await startWorkout(page);
  await skip(page, 11_000);
  await expect(page.getByRole("timer")).toBeInViewport({ ratio: 1 });
  await expect(page.getByRole("button", { name: "Round done" })).toBeVisible();
  await expect(page.getByRole("button", { name: "Stop" })).toBeInViewport({
    ratio: 1,
  });
});

for (const { phase, milliseconds } of [
  { phase: "Work", milliseconds: 11_000 },
  { phase: "Rest", milliseconds: 31_000 },
]) {
  testAccessibility(`the clock during ${phase}`, async (page) => {
    await page.clock.install();
    await page.goto("/workouts/squat-tabata");
    await startWorkout(page);
    await skip(page, milliseconds);
    await page.getByRole("heading", { name: phase }).waitFor();
  });
}
