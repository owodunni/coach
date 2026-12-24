import { expect, type Page, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { openFilters } from "./actions.ts";

test("makes a workout from blocks, with what goes well with them", async ({
  page,
}) => {
  await page.goto("/workouts");
  await page.getByRole("link", { name: "New workout" }).click();
  await page.getByLabel("Name").fill("My deadlifts");
  await expect(page.getByRole("button", { name: "Save" })).toBeDisabled();
  await page.getByLabel("Strength").selectOption("Heavy deadlifts");
  await page.getByRole("button", { name: "Add Burpee engine" }).click();
  await page.getByRole("button", { name: "Add Hinge practice" }).click();
  await page.getByRole("button", { name: "Save" }).click();

  await expect(
    page.getByRole("heading", { name: "My deadlifts" }),
  ).toBeVisible();
  await expect(
    page.getByRole("link", { name: "Hinge practice" }),
  ).toBeVisible();
  await expect(page.getByRole("link", { name: "Burpee engine" })).toBeVisible();
  await page.reload();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();

  await page.getByRole("link", { name: "Edit" }).click();
  await page.getByRole("button", { name: "Delete" }).click();
  await page.getByRole("button", { name: "Yes, delete it" }).click();
  await expect(page.getByRole("heading", { name: "Workouts" })).toBeVisible();
  await expect(page.getByRole("link", { name: "My deadlifts" })).toHaveCount(0);
});

test("makes an exercise, and a block with it", async ({ page }) => {
  await page.goto("/library");
  await page.getByRole("button", { name: "Exercises" }).click();
  await page.getByRole("link", { name: "New exercise" }).click();
  await page.getByLabel("Name").fill("Ring rows");
  await page.getByLabel("Steps").fill("Hang.\nPull.");
  await page.getByRole("button", { name: "Save" }).click();
  await expect(
    page.getByRole("main").getByRole("list").first().getByRole("listitem"),
  ).toContainText(["Hang.", "Pull."]);

  await page.goto("/workouts");
  await page.getByRole("link", { name: "All blocks" }).click();
  await page.getByRole("link", { name: "New block" }).click();
  await page.getByLabel("Name").fill("Rows");
  await page.getByRole("button", { name: "Strength" }).click();
  await page
    .getByRole("combobox", { name: "Exercise" })
    .selectOption("Ring rows");
  await page.getByLabel("Add a pairing").selectOption("Fran (Metcon)");
  await page.getByRole("button", { name: "Save" }).click();
  await expect(page.getByRole("link", { name: "10 Ring rows" })).toBeVisible();
  await page.getByRole("link", { name: "Fran" }).click();
  await expect(page.getByRole("link", { name: /^Rows/ })).toBeVisible();

  await page.goto("/library");
  await page.getByRole("link", { name: "Ring rows" }).click();
  await page.getByRole("link", { name: "Edit" }).click();
  await expect(page.getByText("while it is used by Rows")).toBeVisible();
});

test("composes a workout for the filter, to keep as your own", async ({
  page,
}) => {
  await page.goto("/");
  await openFilters(page);
  await page.getByRole("button", { name: "Barbell" }).click();
  await page.getByRole("button", { name: /^Show \d+ workouts?$/ }).click();
  await page.getByRole("button", { name: "Compose a new workout" }).click();
  await expect(
    page.getByRole("heading", { name: "Composed for you" }),
  ).toBeVisible();
  const name = page.getByRole("heading", { level: 2 });
  const first = await name.textContent();
  await page.getByRole("button", { name: "Compose another" }).click();
  await expect(name).not.toHaveText(first ?? "");
  await page.getByRole("link", { name: "Start workout" }).click();
  await page.reload();
  await page.getByRole("link", { name: "Make my own version" }).click();
  await page.getByLabel("Name").fill("Kept");
  await page.getByRole("button", { name: "Save" }).click();
  await page.goto("/workouts");
  await expect(page.getByRole("link", { name: /^Kept/ })).toContainText(
    "Your own",
  );
});

test("keeps what you typed while you look at something else", async ({
  page,
}) => {
  await page.goto("/workouts/cindy/edit");
  await page.getByLabel("Name").fill("My Cindy");
  await page.getByRole("link", { name: "Make a new block" }).click();
  await page.goBack();
  await expect(page.getByLabel("Name")).toHaveValue("My Cindy");
});

test("does not save over what it cannot read", async ({ page }) => {
  await page.addInitScript(() => {
    localStorage.setItem("saved-own", "{broken");
  });
  await page.goto("/workouts/new");
  await expect(
    page.getByText("What you saved before cannot be read"),
  ).toBeVisible();
});

test("downloads the library, and still has it without a network", async ({
  page,
}) => {
  await answerWithLibrary(page);
  await page.goto("/workouts");
  await expect(page.getByRole("link", { name: "Downloaded" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Fran" })).toHaveCount(0);
  await page.route("**/v1/library", (route) => route.abort());
  await page.reload();
  await expect(page.getByRole("link", { name: "Downloaded" })).toBeVisible();
});

async function answerWithLibrary(page: Page): Promise<void> {
  const active = (id: string, content: object): object => ({
    id,
    status: "active",
    content: { id, ...content },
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
          active("squat", {
            name: "Squats",
            equipment: [],
            summary: "",
            steps: [],
            skills: [],
            scalings: [],
            substitutes: [],
          }),
        ],
        blocks: [
          active("squats", {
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
          active("downloaded", { name: "Downloaded", blocks: ["squats"] }),
        ],
      },
    }),
  );
}

testAccessibility("making a workout", async (page) => {
  await page.goto("/workouts/heavy-fives/edit");
});

testAccessibility("making a block", async (page) => {
  await page.goto("/blocks/cindy/edit");
});

testAccessibility("making an exercise", async (page) => {
  await page.goto("/exercises/double-under/edit");
});

testAccessibility("a workout composed for you", async (page) => {
  await page.goto("/");
  await page.getByRole("button", { name: "Compose a new workout" }).click();
});

testAccessibility("the list of blocks", async (page) => {
  await page.goto("/blocks");
});

testAccessibility("a block", async (page) => {
  await page.goto("/blocks/heavy-deadlifts");
});
