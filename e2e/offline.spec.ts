import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { expect, test } from "@playwright/test";
import { startWorkout } from "./actions.ts";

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

/**
 * Passes on what the tests' server has, until it releases a newer build. Playwright cannot
 * do this: it does not see how a browser looks for another worker.
 */
async function serveReleases(
  origin: string,
): Promise<{ url: string; release: (build: string) => void; server: Server }> {
  let newest: string | undefined;
  const server = createServer((request, response) => {
    void (async (): Promise<void> => {
      const path = request.url ?? "/";
      const answer = await fetch(new URL(path, origin));
      const body = Buffer.from(await answer.arrayBuffer());
      response.setHeader(
        "Content-Type",
        answer.headers.get("Content-Type") ?? "",
      );
      response.end(
        path === "/offline-worker.js" && newest !== undefined
          ? body.toString().replace(/"number":\d+/, `"number":${newest}`)
          : body,
      );
    })();
  });
  await new Promise<void>((resolve) => {
    server.listen(0, "127.0.0.1", resolve);
  });
  const { port } = server.address() as AddressInfo;
  return {
    url: `http://127.0.0.1:${String(port)}`,
    release: (build): void => {
      newest = build;
    },
    server,
  };
}

test("restarts with a newer build when asked", async ({ page, baseURL }) => {
  const newer = "9999999999999";
  const { url, release, server } = await serveReleases(baseURL ?? "");
  const restart = page.getByRole("button", { name: "Restart now" });
  await page.goto(`${url}/settings`);
  await page.evaluate(() => navigator.serviceWorker.ready);
  await expect(restart).toBeHidden();

  release(newer);
  await page.reload();
  await restart.click();
  // Not `poll`, which gives up when the app reloads while it asks.
  await expect(async () => {
    expect(await page.evaluate(() => caches.keys())).toEqual([newer]);
    await expect(restart).toBeHidden({ timeout: 100 });
  }).toPass({ timeout: 5000 });
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();
  server.closeAllConnections();
  server.close();
});
