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

test("can be put on the home screen", async ({ page, request }) => {
  await page.goto("/");
  const manifest = (await (
    await request.get("/manifest.webmanifest")
  ).json()) as {
    readonly display: string;
    readonly icons: readonly { readonly src: string }[];
  };
  expect(manifest.display).toBe("standalone");
  const icon = page.locator('link[rel="apple-touch-icon"]');
  const images = [
    await icon.getAttribute("href"),
    ...manifest.icons.map(({ src }) => src),
  ];
  for (const image of images) {
    const response = await request.get(image ?? "");
    expect(response.headers()["content-type"]).toMatch(/^image\//);
  }
});
