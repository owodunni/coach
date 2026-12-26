import { expect, type Locator, type Page } from "@playwright/test";

export async function openFilters(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Filters" }).click();
}

export async function unfoldGroup(page: Page, group: string): Promise<void> {
  await page.getByRole("button", { name: group }).click();
}

export async function openChanges(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Change", exact: true }).click();
}

export async function startWorkout(page: Page): Promise<void> {
  await page.getByRole("button", { name: "Start workout" }).click();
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

/** One workout with five squats. Lunges are their substitute, and the other way round. */
export async function answerWithLibrary(page: Page): Promise<void> {
  const offered = (id: string, content: object): object => ({
    id,
    retired: false,
    ...content,
  });
  const set = {
    target: { type: "reps", count: 5 },
    load: null,
    exercise: "squat",
    note: null,
  };
  await page.route("**/v1/library", (route) =>
    route.fulfill({
      json: {
        exercises: [
          offered("squat", {
            name: "Squats",
            equipment: [],
            summary: "",
            steps: [],
            skills: [],
            scalings: [],
            substitutes: ["lunge"],
          }),
          offered("lunge", {
            name: "Lunges",
            equipment: [],
            summary: "",
            steps: [],
            skills: [],
            scalings: [],
            substitutes: ["squat"],
          }),
        ],
        blocks: [
          offered("squats", {
            name: "Squats",
            kind: "metcon",
            company: "solo",
            prescription: {
              format: { type: "amrap", seconds: 600 },
              rounds: [[set]],
            },
            pairings: [],
          }),
        ],
        workouts: [
          offered("downloaded", { name: "Downloaded", blocks: ["squats"] }),
        ],
      },
    }),
  );
}
