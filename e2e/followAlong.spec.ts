import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { offered, startWorkout } from "./actions.ts";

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

async function startFlow(page: Page, blocks = ["first"]): Promise<void> {
  await page.route("https://www.youtube-nocookie.com/**", (route) =>
    route.fulfill({ contentType: "text/html", body: player }),
  );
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
