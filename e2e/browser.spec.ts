import { expect, test, type Page } from "@playwright/test";
import { startWorkout } from "./actions.ts";
import { skip } from "./clockTime.ts";

interface Browser {
  readonly locks: () => Promise<number>;
  readonly tones: () => Promise<number[]>;
  readonly contexts: () => Promise<number>;
  readonly turn: (visibility: "hidden" | "visible") => Promise<void>;
}

/** Stands in for what a phone's browser does with its screen and its sound. */
async function open(page: Page, address: string): Promise<Browser> {
  await page.clock.install();
  await page.addInitScript(() => {
    const seen = { locks: [] as EventTarget[], tones: [] as number[] };
    let contexts = 0;
    let visibility = "visible";
    Object.defineProperty(document, "visibilityState", {
      get: () => visibility,
    });
    Object.defineProperty(navigator, "wakeLock", {
      value: {
        request: () => {
          const lock = Object.assign(new EventTarget(), {
            released: false,
            release: () => {
              lock.released = true;
              return Promise.resolve();
            },
          });
          seen.locks.push(lock);
          return Promise.resolve(lock);
        },
      },
    });
    const RealContext = window.AudioContext;
    window.AudioContext = class extends RealContext {
      constructor() {
        super();
        contexts++;
      }
      override createOscillator(): OscillatorNode {
        const oscillator = super.createOscillator();
        const start = oscillator.start.bind(oscillator);
        oscillator.start = (): void => {
          seen.tones.push(oscillator.frequency.value);
          start();
        };
        return oscillator;
      }
    };
    Object.assign(window, {
      heldLocks: () =>
        seen.locks.filter((lock) => !(lock as WakeLockSentinel).released)
          .length,
      tones: () => seen.tones,
      contexts: () => contexts,
      turn: (next: string) => {
        visibility = next;
        if (next === "hidden") {
          seen.locks.forEach((lock) => Object.assign(lock, { released: true }));
        }
        document.dispatchEvent(new Event("visibilitychange"));
      },
    });
  });
  await page.goto(address);
  return {
    locks: () => page.evaluate<number>("heldLocks()"),
    tones: () => page.evaluate<number[]>("tones()"),
    contexts: () => page.evaluate<number>("contexts()"),
    turn: (visibility) => page.evaluate(`turn("${visibility}")`),
  };
}

test("keeps the screen on while the clock runs", async ({ page }) => {
  const browser = await open(page, "/workouts/cindy");
  expect(await browser.locks()).toBe(0);
  await startWorkout(page);
  await skip(page, 1_000);
  await expect.poll(browser.locks).toBe(1);

  await browser.turn("hidden");
  expect(await browser.locks()).toBe(0);
  await browser.turn("visible");
  await expect.poll(browser.locks).toBe(1);

  await page.getByRole("button", { name: "Pause" }).click();
  await expect.poll(browser.locks).toBe(0);
  await page.getByRole("button", { name: "Resume" }).click();
  await skip(page, 1_000);
  await expect.poll(browser.locks).toBe(1);

  await page.getByRole("button", { name: "Stop" }).click();
  await expect.poll(browser.locks).toBe(0);
});

test("starts the audio at a tap, for the cues that come later", async ({
  page,
}) => {
  const browser = await open(page, "/workouts/cindy");
  expect(await browser.contexts()).toBe(0);
  await startWorkout(page);
  expect(await browser.contexts()).toBe(1);
  expect(await browser.tones()).toEqual([]);
  await skip(page, 5_000);
  await expect.poll(browser.tones).toEqual([660]);
  await skip(page, 5_000);
  await expect.poll(browser.tones).toEqual([660, 1320]);
  expect(await browser.contexts()).toBe(1);
});
