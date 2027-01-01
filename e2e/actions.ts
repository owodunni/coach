import { expect, type Locator, type Page } from "@playwright/test";

export async function openFilters(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Filters" }).click();
}

export async function unfoldGroup(page: Page, group: string): Promise<void> {
  await page.getByRole("button", { name: group }).click();
}

/** It has the buttons to remove the block and to get another warm-up. */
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
