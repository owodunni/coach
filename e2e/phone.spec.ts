import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { startClock } from "./actions.ts";
import { skip } from "./clockTime.ts";

interface Tone {
  readonly hertz: number;
  readonly seconds: number;
}

interface ShownClock {
  readonly kind: string;
  readonly title?: string;
  readonly detail?: string;
  readonly readings?: readonly { readonly title: string }[];
  readonly cues?: readonly (Tone & { readonly at: number })[];
}

interface Phone {
  readonly shown: () => Promise<ShownClock | null>;
  readonly tones: () => Promise<Tone[]>;
  readonly press: (press: "pause" | "resume") => Promise<void>;
}

/**
 * Tests what `src/Clock/phone.ts` tells Android, and what it does with a press on the
 * notification. This stands in for `ClockPlugin.kt`, which only a phone can run.
 */
async function openOnPhone(page: Page, address: string): Promise<Phone> {
  await page.clock.install();
  await page.addInitScript(() => {
    const phone = { shown: null, tones: [] as unknown[] };
    const callbacks: ((message: unknown) => void)[] = [];
    let presses = 0;
    let onPress: ((message: unknown) => void) | undefined;
    Object.defineProperty(navigator, "userAgent", { value: "Android" });
    Object.assign(window, {
      isTauri: true,
      phone,
      press: (press: string) => {
        onPress?.({
          message: { press, at: Date.now() },
          index: presses++,
        });
      },
      __TAURI_INTERNALS__: {
        transformCallback: (callback: (message: unknown) => void) =>
          callbacks.push(callback) - 1,
        invoke: (command: string, args: Record<string, unknown>) => {
          if (command === "show_clock") {
            Object.assign(phone, { shown: args["clock"] });
          } else if (command === "play_tone") {
            phone.tones.push(args["tone"]);
          } else if (command === "listen_to_clock") {
            const { id } = args["presses"] as { readonly id: number };
            onPress = callbacks[id];
          } else {
            return Promise.reject(new Error(command));
          }
          return Promise.resolve();
        },
      },
    });
  });
  await page.goto(address);
  const read = <Value>(part: string): Promise<Value> =>
    page.evaluate(
      (part) =>
        (window as unknown as { phone: Record<string, unknown> }).phone[part],
      part,
    ) as Promise<Value>;
  return {
    shown: () => read("shown"),
    tones: () => read("tones"),
    press: (press) =>
      page.evaluate((press) => {
        (window as unknown as { press: (press: string) => void }).press(press);
      }, press),
  };
}

test("tells the phone all that is to come, and when the clock stops", async ({
  page,
}) => {
  const phone = await openOnPhone(page, "/workouts/squat-tabata");
  await startClock(page);
  await skip(page, 1_000);
  const shown = await phone.shown();
  expect(shown?.kind).toBe("ticking");
  expect(shown?.readings).toHaveLength(16);
  expect(shown?.cues?.slice(4, 6)).toMatchObject([
    { hertz: 660, seconds: 0.15 },
    { hertz: 1320, seconds: 0.7 },
  ]);
  // The phone plays the cues of the timeline by itself.
  await skip(page, 30_000);
  expect(await phone.tones()).toEqual([]);
  await page.getByRole("button", { name: "Stop" }).click();
  await expect.poll(phone.shown).toBeNull();
});

test("follows a press on the notification", async ({ page }) => {
  const phone = await openOnPhone(page, "/workouts/cindy");
  await startClock(page);
  await skip(page, 70_000);
  await phone.press("pause");
  await expect(page.getByRole("button", { name: "Resume" })).toBeVisible();
  await expect
    .poll(phone.shown)
    .toMatchObject({ kind: "paused", title: "Paused" });
  await phone.press("resume");
  await expect(page.getByRole("button", { name: "Pause" })).toBeVisible();
  await expect.poll(phone.shown).toMatchObject({ kind: "ticking" });
});

test("asks the phone for the cue of a round that the athlete ends", async ({
  page,
}) => {
  const phone = await openOnPhone(page, "/workouts/fran");
  await startClock(page);
  await skip(page, 70_000);
  const roundDone = page.getByRole("button", { name: "Round done" });
  await roundDone.click();
  await expect(page.getByText("2 rounds left")).toBeVisible();
  await roundDone.click();
  await expect(page.getByText("Last round")).toBeVisible();
  await page.getByRole("button", { name: "Finish" }).click();
  await expect.poll(phone.tones).toEqual([{ hertz: 1320, seconds: 1.5 }]);
  expect(await phone.shown()).toBeNull();
});

for (const { phase, milliseconds } of [
  { phase: "Work", milliseconds: 11_000 },
  { phase: "Rest", milliseconds: 31_000 },
]) {
  testAccessibility(`the bar of the clock during ${phase}`, async (page) => {
    await page.clock.install();
    await page.goto("/workouts/squat-tabata");
    await startClock(page);
    await page.goBack();
    await skip(page, milliseconds);
    await page.getByRole("link", { name: phase }).first().waitFor();
  });
}
