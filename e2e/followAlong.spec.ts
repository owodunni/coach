import { expect, test, type Page } from "@playwright/test";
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
  await page.route("**/v1/changes?*", (route) =>
    route.fulfill({
      json: {
        series: "a",
        since: 0,
        next: 3,
        more: false,
        changes: [
          flow("first", 1, "LxzLP2GQjNQ"),
          flow("second", 2, "82jNjDS19lg"),
          offered("workouts", "mace-flow", 1, { name: "Mace flow", blocks }),
        ],
      },
    }),
  );
  await page.goto("/workouts/mace-flow");
  await startWorkout(page);
}

async function tellPlayer(page: Page, script: string): Promise<void> {
  await page
    .frameLocator("follow-along iframe")
    .locator("html")
    .evaluate((_, code) => {
      window.eval(code);
    }, script);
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

/** Two blocks of two holds, with one video beside them. */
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
  await page.route("**/v1/changes?*", (route) =>
    route.fulfill({
      json: {
        series: "a",
        since: 0,
        next: 4,
        more: false,
        changes: [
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
        ],
      },
    }),
  );
  await page.clock.install();
  await page.goto("/workouts/push-day");
  await startWorkout(page);
}

test("the clock starts with the video beside it, which goes on in the next block", async ({
  page,
}) => {
  await answerAsYouTube(page);
  await startBesideVideo(page);
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  const frame = page.locator("follow-along iframe");
  const player = await frame.elementHandle();
  const isSame = (): Promise<boolean> =>
    frame.evaluate((now, before) => now === before, player);

  await skip(page, 31_000);
  await expect(page.getByRole("heading", { name: "Rest" })).toBeVisible();
  await tellPlayer(page, "move({ playerState: 2, currentTime: 42 })");
  await skip(page, 40_000);
  await page.getByRole("button", { name: /^Next: / }).click();
  await skip(page, 11_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
  expect(await isSame()).toBe(true);

  await page.getByRole("button", { name: "Back" }).click();
  await page.getByRole("region", { name: "Clock" }).getByRole("link").click();
  await expect(frame).toHaveAttribute("src", /autoplay=0&start=42/);
  await skip(page, 60_000);
  await expect(page.getByRole("button", { name: "Done" })).toBeVisible();
});

test("the clock takes the screen when the video beside it cannot play", async ({
  page,
}) => {
  await page.route("https://www.youtube-nocookie.com/**", (route) =>
    route.fulfill({
      contentType: "text/html",
      body: player.replace("playerState: 1", "playerState: -1"),
    }),
  );
  await startBesideVideo(page);
  await skip(page, 11_000);
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  await tellPlayer(page, "fail()");
  await expect(page.getByRole("alert")).toContainText("cannot play");
  await skip(page, 11_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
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
