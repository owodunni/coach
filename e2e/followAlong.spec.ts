import { expect, test, type Locator, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { offered, startWorkout } from "./actions.ts";
import { skip } from "./clockTime.ts";

/** Says where it is when asked to listen, as YouTube's player does. */
const player = `<!doctype html><title>Player</title><script>
  const tell = (message) => parent.postMessage(JSON.stringify(message), "*");
  window.move = (info) => tell({ event: "infoDelivery", info });
  window.fail = () => tell({ event: "onError", info: 150 });
  addEventListener("message", ({ data }) => {
    if (JSON.parse(data).event === "listening") {
      move({ playerState: 1, currentTime: Number(new URL(location).searchParams.get("start")) });
    }
  });
</script>`;

async function answerAsYouTube(page: Page): Promise<void> {
  await page.route("https://www.youtube-nocookie.com/**", (route) =>
    route.fulfill({ contentType: "text/html", body: player }),
  );
}

async function startWith(
  page: Page,
  workout: string,
  changes: object[],
): Promise<void> {
  await page.route("**/v1/changes?*", (route) =>
    route.fulfill({
      json: {
        series: "a",
        since: 0,
        next: changes.length,
        more: false,
        changes,
      },
    }),
  );
  await page.goto(`/workouts/${workout}`);
  await startWorkout(page);
}

async function startFlow(page: Page, blocks = ["first"]): Promise<void> {
  await answerAsYouTube(page);
  const flow = (id: string, position: number, video: string): object =>
    offered("blocks", id, position, {
      name: id,
      kind: "flow",
      style: "flow",
      company: "solo",
      prescription: {
        format: { type: "followAlong", video, seconds: 600, equipment: [] },
        rounds: [[]],
      },
      pairings: [],
    });
  await startWith(page, "mace-flow", [
    flow("first", 1, "LxzLP2GQjNQ"),
    flow("second", 2, "82jNjDS19lg"),
    offered("workouts", "mace-flow", 1, { name: "Mace flow", blocks }),
  ]);
}

async function tellPlayer(page: Page, script: string): Promise<void> {
  await page
    .frameLocator("follow-along iframe")
    .locator("html")
    .evaluate((_, code) => {
      window.eval(code);
    }, script);
}

async function boxOf(
  locator: Locator,
): Promise<{ x: number; y: number; width: number; height: number }> {
  const box = await locator.boundingBox();
  if (!box) {
    throw new Error("It is not on the screen.");
  }
  return box;
}

test("the video fills the screen, and its end ends the workout", async ({
  page,
}) => {
  await startFlow(page);
  const video = page.locator("follow-along iframe");
  const screen = page.viewportSize() ?? { width: 0, height: 0 };
  const box = await video.boundingBox();
  expect(box?.width).toBe(screen.width);
  expect(box?.height).toBeGreaterThan(screen.height - 60);
  await tellPlayer(page, "move({ playerState: 0 })");
  await expect(page.getByRole("heading", { name: "Well done!" })).toBeVisible();
});

async function startBesideVideo(page: Page): Promise<void> {
  const hold = {
    target: { type: "seconds", count: 20 },
    load: null,
    exercise: "plank",
    note: null,
  };
  const block = (id: string, position: number): object =>
    offered("blocks", id, position, {
      name: id,
      kind: "strength",
      style: "calisthenics",
      company: "solo",
      prescription: {
        format: {
          type: "intervals",
          rounds: 2,
          workSeconds: 20,
          restSeconds: 10,
        },
        rounds: [[hold]],
      },
      pairings: [],
    });
  await page.clock.install();
  await startWith(page, "push-day", [
    offered("exercises", "plank", 1, {
      name: "Plank",
      equipment: [],
      summary: "",
      steps: [],
      skills: [],
      scalings: [],
      substitutes: [],
    }),
    block("first", 1),
    block("second", 2),
    offered("workouts", "push-day", 1, {
      name: "Push day",
      blocks: ["first", "second"],
      video: "LxzLP2GQjNQ",
    }),
  ]);
}

test("the clock starts with the video beside it, which goes on in the next block", async ({
  page,
}) => {
  await answerAsYouTube(page);
  await startBesideVideo(page);
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  const frame = page.locator("follow-along iframe");
  const before = await frame.elementHandle();
  const expectSamePlayer = async (): Promise<void> => {
    expect(await frame.evaluate((now, then) => now === then, before)).toBe(
      true,
    );
  };

  await skip(page, 31_000);
  await expect(page.getByRole("heading", { name: "Rest" })).toBeVisible();
  await tellPlayer(page, "move({ playerState: 2, currentTime: 42 })");
  await skip(page, 40_000);
  await page.getByRole("button", { name: /^Next: / }).click();
  await skip(page, 11_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  await expectSamePlayer();
  await page.getByRole("button", { name: "Make the video smaller" }).click();
  await expect(
    page.getByRole("button", { name: "Make the video larger" }),
  ).toBeVisible();
  await expectSamePlayer();
  const card = page.locator("floats-over");
  const room = await boxOf(page.getByRole("main"));
  const start = await boxOf(card);
  await page.mouse.move(start.x + start.width / 2, start.y + 20);
  await page.mouse.down();
  await page.mouse.move(start.x + start.width / 2 - 50, start.y + 120);
  expect(await boxOf(card)).toEqual({
    ...start,
    x: start.x - 50,
    y: start.y + 100,
  });
  await page.mouse.move(0, 5000);
  await page.mouse.up();
  const end = await boxOf(card);
  expect(end.x).toBe(room.x);
  expect(end.y + end.height).toBe(room.y + room.height);
  await expectSamePlayer();

  await page.getByRole("button", { name: "Back" }).click();
  await page.getByRole("region", { name: "Clock" }).getByRole("link").click();
  await expect(frame).toHaveAttribute("src", /autoplay=0&start=42/);
  await page.getByRole("button", { name: "Close the video" }).click();
  await expect(frame).toBeHidden();
  await skip(page, 60_000);
  await expect(page.getByRole("button", { name: "Done" })).toBeVisible();
});

test("comes back to where the video was", async ({ page }) => {
  await startFlow(page);
  await tellPlayer(page, "move({ playerState: 1, currentTime: 90.4 })");
  await page.getByRole("button", { name: "Back" }).click();
  const bar = page.getByRole("region", { name: "Clock" });
  await expect(bar.getByRole("timer")).toHaveText("1:30");
  await bar.getByRole("link").click();
  await expect(page.locator("follow-along iframe")).toHaveAttribute(
    "src",
    /start=90/,
  );
});

test("a video that cannot play says so, and the next block has its own", async ({
  page,
}) => {
  await startFlow(page, ["first", "second"]);
  await tellPlayer(page, "fail()");
  await expect(page.getByRole("alert")).toContainText("cannot play");
  await page.getByRole("button", { name: /Next/ }).click();
  await expect(page.locator("follow-along iframe")).toHaveAttribute(
    "src",
    /82jNjDS19lg/,
  );
});

testAccessibility("a follow-along", (page) => startFlow(page));

testAccessibility("the clock beside a video", async (page) => {
  await answerAsYouTube(page);
  await startBesideVideo(page);
  await skip(page, 11_000);
  await page.getByRole("heading", { name: "Work" }).waitFor();
});
