import { expect, type Locator, type Page } from "@playwright/test";

export async function openFilters(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Filters" }).click();
}

export async function unfoldGroup(page: Page, group: string): Promise<void> {
  await page.getByRole("button", { name: group }).click();
}

export async function unfoldFirstBlock(page: Page): Promise<void> {
  const unfolded = page.getByRole("button", {
    name: /^What to do in /,
    expanded: true,
  });
  const folded = page
    .getByRole("button", { name: /^What to do in /, expanded: false })
    .first();
  await expect(folded).toBeVisible();
  const unfoldedBefore = await unfolded.count();
  await folded.click();
  await expect(unfolded).toHaveCount(unfoldedBefore + 1);
}

/** The times are part of the touches, so that a busy computer does not turn a slow swipe into a fling. */
export async function swipe(
  page: Page,
  from: Locator,
  {
    distance,
    seconds,
    isSideways = false,
  }: {
    readonly distance: number;
    readonly seconds: number;
    readonly isSideways?: boolean;
  },
): Promise<void> {
  const { x, y } = (await from.boundingBox()) ?? { x: 0, y: 0 };
  const browser = await page.context().newCDPSession(page);
  const start = Date.now() / 1000;
  const steps = 10;
  for (let step = 0; step <= steps; step += 1) {
    const moved = (distance * step) / steps;
    await browser.send("Input.dispatchTouchEvent", {
      type: step === 0 ? "touchStart" : "touchMove",
      touchPoints: [
        {
          x: x + 5 + (isSideways ? moved : 0),
          y: y + 5 + (isSideways ? 0 : moved),
        },
      ],
      timestamp: start + (seconds * step) / steps,
    });
  }
  await browser.send("Input.dispatchTouchEvent", {
    type: "touchEnd",
    touchPoints: [],
    timestamp: start + seconds,
  });
}

export async function swipeAway(page: Page, block: Locator): Promise<void> {
  // The card that was swiped away before it can still be on its way back.
  await expect(block.locator("xpath=ancestor::swipe-away")).toHaveCSS(
    "transform",
    "none",
  );
  await swipe(page, block, { distance: 200, seconds: 0.2, isSideways: true });
}

export async function openChanges(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Change", exact: true }).click();
}

export async function startWorkout(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Start workout" }).click();
}

/** Its spec is preferences.spec.ts. Elsewhere it would lie over what comes next. */
export async function skipExplanations(page: Page): Promise<void> {
  await page.addInitScript(() => {
    localStorage.setItem(
      "saved-explained",
      JSON.stringify(
        ["exercise", "block", "workout", "equipment"].map(
          (kind) => `explain-${kind}`,
        ),
      ),
    );
  });
}

export async function expectNoSidewaysScroll(part: Locator): Promise<void> {
  expect(await part.evaluate((el) => el.scrollWidth <= el.clientWidth)).toBe(
    true,
  );
}

export async function comeBackToApp(page: Page): Promise<void> {
  await page.evaluate(() =>
    document.dispatchEvent(new Event("visibilitychange")),
  );
}

export function offered(
  collection: string,
  id: string,
  position: number,
  content: object,
): object {
  return {
    collection,
    id,
    item: { id, position, retired: false, ...content },
  };
}

/** In two pages, with a workout before the block it needs. */
export async function answerWithLibrary(page: Page): Promise<void> {
  const set = {
    target: { type: "reps", count: 5 },
    load: null,
    exercise: "squat",
    note: null,
  };
  const workout = offered("workouts", "downloaded", 1, {
    name: "Downloaded",
    blocks: ["squats"],
  });
  const block = offered("blocks", "squats", 1, {
    name: "Squats",
    kind: "metcon",
    company: "solo",
    prescription: {
      format: { type: "amrap", seconds: 600 },
      rounds: [[set]],
    },
    pairings: [],
  });
  const exercise = (
    id: string,
    position: number,
    name: string,
    substitute: string,
  ): object =>
    offered("exercises", id, position, {
      name,
      equipment: [],
      summary: "",
      steps: [],
      skills: [],
      scalings: [],
      substitutes: [substitute],
    });
  await page.route("**/v1/changes?*", (route) => {
    const isFirst = route.request().url().endsWith("since=0");
    return route.fulfill({
      json: isFirst
        ? { series: "a", since: 0, next: 1, more: true, changes: [workout] }
        : {
            series: "a",
            since: 1,
            next: 4,
            more: false,
            changes: [
              block,
              exercise("squat", 1, "Squats", "lunge"),
              exercise("lunge", 2, "Lunges", "squat"),
            ],
          },
    });
  });
}
