import { once } from "node:events";
import { createServer } from "node:http";
import type { AddressInfo } from "node:net";
import { expect, test } from "@playwright/test";
import { comeBackToApp, startWorkout } from "./actions.ts";

test.use({ serviceWorkers: "allow" });

test("starts and runs a workout without a network", async ({
  page,
  context,
}) => {
  await page.goto("/");
  await page.evaluate(() => navigator.serviceWorker.ready);
  await context.setOffline(true);
  await page.goto("/workouts/cindy");
  await startWorkout(page);
  await expect(page.getByRole("timer")).toBeVisible();
  await page.goto("/settings");
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();
});

test("restarts with a newer build when asked", async ({ page, baseURL }) => {
  let build = "1";
  let hasLookedByItself = false;
  // Passes on the tests' server, with a worker of `build`. Playwright cannot do this: it
  // does not see how a browser looks for another worker.
  const server = createServer((request, response) => {
    void (async (): Promise<void> => {
      const path = request.url ?? "/";
      const isWorker = path === "/offline-worker.js";
      const answer = await fetch(new URL(path, baseURL));
      const body = Buffer.from(await answer.arrayBuffer());
      hasLookedByItself ||=
        isWorker && request.headers.referer?.endsWith(path) === true;
      response.setHeader(
        "Content-Type",
        answer.headers.get("Content-Type") ?? "",
      );
      response.end(
        isWorker
          ? body.toString().replace(/"number":\d+/, `"number":${build}`)
          : body,
      );
    })();
  });
  await once(server.listen(0, "127.0.0.1"), "listening");
  const { port } = server.address() as AddressInfo;
  const restart = page.getByRole("button", { name: "Restart now" });
  await page.goto(`http://127.0.0.1:${String(port)}/settings`);
  await page.evaluate(() => navigator.serviceWorker.ready);
  await expect(restart).toBeHidden();

  build = "2";
  await page.reload();
  await restart.waitFor();
  hasLookedByItself = false;
  await restart.click();
  // Not `poll`, which gives up when the app reloads while it asks.
  await expect(async () => {
    expect(await page.evaluate(() => caches.keys())).toEqual(["2"]);
  }).toPass({ timeout: 5000 });
  await expect(restart).toBeHidden();
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();

  // The worker makes the browser look some time after a start, which is not what this tests.
  await expect.poll(() => hasLookedByItself).toBe(true);
  build = "3";
  // Again and again, because the browser drops the question while it is still busy with its own look.
  await expect(async () => {
    await comeBackToApp(page);
    await expect(restart).toBeVisible({ timeout: 500 });
  }).toPass({ timeout: 5000 });
  server.close();
});
