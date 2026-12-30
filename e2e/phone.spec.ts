import { expect, test, type Page } from "@playwright/test";
import type { Ports } from "../src/Main.elm";
import { startWorkout } from "./actions.ts";
import { skip } from "./clockTime.ts";

type ShownClock = Parameters<
  Parameters<Ports["showOnPhone"]["subscribe"]>[0]
>[0];

interface Phone {
  readonly shown: () => Promise<ShownClock>;
  readonly tones: () => Promise<unknown[]>;
  readonly barsAreDark: () => Promise<boolean>;
  readonly barsAreHidden: () => Promise<boolean>;
  readonly press: (
    press: "pause" | "resume" | "roundDone",
    round?: number,
  ) => Promise<void>;
}

/** Stands in for `ClockPlugin.kt` and `BarsPlugin.kt`, which only a phone can run. */
async function openOnPhone(page: Page, address: string): Promise<Phone> {
  await page.clock.install();
  await page.addInitScript(() => {
    const phone = {
      shown: null as unknown,
      tones: [] as unknown[],
      barsAreDark: null as unknown,
      barsAreHidden: null as unknown,
    };
    const callbacks: ((message: unknown) => void)[] = [];
    let presses = 0;
    let onPress: ((message: unknown) => void) | undefined;
    Object.defineProperty(navigator, "userAgent", { value: "Android" });
    Object.assign(window, {
      isTauri: true,
      phone,
      press: (press: string, round?: number) => {
        onPress?.({
          message: { press, at: Date.now(), round },
          index: presses++,
        });
      },
      __TAURI_INTERNALS__: {
        transformCallback: (callback: (message: unknown) => void) =>
          callbacks.push(callback) - 1,
        invoke: (command: string, args?: Record<string, unknown>) => {
          if (command === "plugin:clock|show") {
            phone.shown = args;
          } else if (command === "plugin:clock|stop") {
            phone.shown = null;
          } else if (command === "plugin:clock|play") {
            phone.tones.push(args);
          } else if (command === "plugin:clock|listen") {
            const { id } = args?.["presses"] as { readonly id: number };
            onPress = callbacks[id];
          } else if (command === "plugin:bars|wear") {
            phone.barsAreDark = args?.["dark"];
          } else if (command === "plugin:bars|hide") {
            phone.barsAreHidden = args?.["hidden"];
          } else {
            return Promise.reject(new Error(command));
          }
          return Promise.resolve();
        },
      },
    });
  });
  await page.goto(address);
  return {
    shown: () => page.evaluate<ShownClock>("phone.shown"),
    tones: () => page.evaluate<unknown[]>("phone.tones"),
    barsAreDark: () => page.evaluate<boolean>("phone.barsAreDark"),
    barsAreHidden: () => page.evaluate<boolean>("phone.barsAreHidden"),
    press: (press, round) =>
      page.evaluate(`press(${JSON.stringify([press, round]).slice(1, -1)})`),
  };
}

test("tells the phone all that is to come, and when the clock stops", async ({
  page,
}) => {
  const phone = await openOnPhone(page, "/workouts/squat-tabata");
  await startWorkout(page);
  await skip(page, 1_000);
  const shown = await phone.shown();
  expect(shown?.readings).toHaveLength(16);
  expect(shown?.cues.slice(4, 6)).toMatchObject([
    { tone: { hertz: 660, seconds: 0.15 } },
    { tone: { hertz: 1320, seconds: 0.7 } },
  ]);
  await skip(page, 30_000);
  expect(await phone.tones()).toEqual([]);
  await page.getByRole("button", { name: "Stop" }).click();
  await expect.poll(phone.shown).toBeNull();
});

test("follows a press on the notification", async ({ page }) => {
  const phone = await openOnPhone(page, "/workouts/cindy");
  await startWorkout(page);
  await skip(page, 70_000);
  await phone.press("pause");
  await expect(page.getByRole("button", { name: "Resume" })).toBeVisible();
  await expect.poll(phone.shown).toMatchObject({
    endsAt: null,
    readings: [{ phase: "work", title: "Work · Round 1" }],
  });
  await phone.press("resume");
  await expect(page.getByRole("button", { name: "Pause" })).toBeVisible();
  await expect.poll(phone.shown).toMatchObject({ endsAt: expect.any(Number) });
  await phone.press("roundDone", 1);
  await expect(page.getByText("Round 2", { exact: true })).toBeVisible();
  await expect
    .poll(async () => (await phone.shown())?.readings.at(-1)?.roundToEnd)
    .toEqual({ number: 2, label: "Round done" });
});

test("asks the phone for the cue of a round that the athlete ends", async ({
  page,
}) => {
  const phone = await openOnPhone(page, "/workouts/fran");
  await startWorkout(page);
  await skip(page, 70_000);
  const roundDone = page.getByRole("button", { name: "Round done" });
  await roundDone.click();
  await expect(page.getByText("Round 2 of 3")).toBeVisible();
  await roundDone.click();
  await expect(page.getByText("Round 3 of 3")).toBeVisible();
  await page.getByRole("button", { name: "Finish" }).click();
  await expect.poll(phone.tones).toEqual([{ hertz: 1320, seconds: 1.5 }]);
  await expect.poll(phone.shown).toBeNull();
});

test("colours the bars of the phone for what Coach shows", async ({ page }) => {
  await page.emulateMedia({ colorScheme: "light" });
  const phone = await openOnPhone(page, "/settings");
  await expect.poll(phone.barsAreDark).toBe(false);
  await page.emulateMedia({ colorScheme: "dark" });
  await expect.poll(phone.barsAreDark).toBe(true);
  await page.getByRole("button", { name: "Light" }).click();
  await expect.poll(phone.barsAreDark).toBe(false);
  await page.reload();
  await expect.poll(phone.barsAreDark).toBe(false);
  await page.getByRole("button", { name: "Follow system" }).click();
  await expect.poll(phone.barsAreDark).toBe(true);
});

test("hides the bars of the phone only while the screen of the clock is shown", async ({
  page,
}) => {
  const phone = await openOnPhone(page, "/workouts/cindy");
  await expect.poll(phone.barsAreHidden).toBe(false);
  await startWorkout(page);
  await expect.poll(phone.barsAreHidden).toBe(true);
  await page.goBack();
  await expect.poll(phone.barsAreHidden).toBe(false);
  const bar = page.getByRole("region", { name: "Clock" });
  await bar.getByRole("link").click();
  await expect.poll(phone.barsAreHidden).toBe(true);
  await page.getByRole("button", { name: "Stop" }).click();
  await expect.poll(phone.barsAreHidden).toBe(false);
});
