import { expect, test } from "@playwright/test";
import { openFilters, startClock } from "./actions.ts";
import { skip } from "./clockTime.ts";

test("goes from the workout of the day to the clock and back", async ({
  page,
}) => {
  await page.goto("/");
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await page.getByRole("link", { name: "Start workout" }).click();
  await startClock(page);
  await expect(page.getByRole("heading", { name: "Get ready" })).toBeVisible();
  await expect(page.getByRole("navigation")).toBeHidden();
  await page.getByRole("button", { name: "Stop" }).click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();
});

test("the tabs fill the screen behind the bars of the phone, and stay clear of them", async ({
  page,
}) => {
  const browser = await page.context().newCDPSession(page);
  await browser.send("Emulation.setSafeAreaInsetsOverride", {
    insets: { top: 40, bottom: 48, right: 30 },
  });
  await page.goto("/");
  const tabs = page.getByRole("navigation");
  const { width, height } = page.viewportSize() ?? { width: 0, height: 0 };
  const bar = await tabs.locator("..").boundingBox();
  expect((bar?.y ?? 0) + (bar?.height ?? 0)).toBe(height);
  expect(bar).toMatchObject({ x: 0, width });
  const links = await tabs.boundingBox();
  expect((links?.y ?? 0) + (links?.height ?? 0)).toBe(height - 48);
  expect(links).toMatchObject({ x: 0, width: width - 30 });
});

test("goes back to where you came from, and to the settings from anywhere", async ({
  page,
}) => {
  await page.goto("/workouts");
  await expect(page.getByRole("button", { name: "Back" })).toBeHidden();
  await page.getByRole("link", { name: "Cindy" }).click();
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(page.getByRole("heading", { name: "Settings" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Settings" })).toBeHidden();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(page.getByRole("heading", { name: "Cindy" })).toBeVisible();
  await page.getByRole("button", { name: "Back" }).click();
  await expect(page.getByRole("heading", { name: "Workouts" })).toBeVisible();
});

for (const { address, open, name } of [
  { address: "/", open: "Filters", name: "Workout of the day" },
  { address: "/workouts", open: "Filters", name: "Workouts" },
  { address: "/workouts/cindy", open: "Change", name: "Cindy" },
]) {
  test(`going back closes the sheet of ${address}, then leaves`, async ({
    page,
  }) => {
    await page.goto("/timer");
    await page.goto(address);
    const sheet = page.getByRole("dialog");
    const title = page.getByRole("heading", { level: 1, name });
    await page.getByRole("button", { name: open }).click();
    await expect(sheet).toBeVisible();
    await page.goBack();
    await expect(sheet).toBeHidden();
    await expect(title).toBeVisible();

    await page.getByRole("button", { name: open }).click();
    await sheet.getByRole("button", { name: /^(Show|Done)/ }).click();
    await expect(sheet).toBeHidden();
    await expect(title).toBeVisible();
    await page.goBack();
    await expect(page.getByRole("heading", { name: "Timer" })).toBeVisible();
  });
}

test("a sheet does not open by itself after a reload", async ({ page }) => {
  await page.goto("/");
  await openFilters(page);
  await expect(page.getByRole("dialog")).toBeVisible();
  await page.reload();
  await expect(
    page.getByRole("heading", { name: "Workout of the day" }),
  ).toBeVisible();
  await expect(page.getByRole("dialog")).toBeHidden();
  await expect(page).toHaveURL("/");
});

for (const { address, next } of [
  { address: "/", next: "Start workout" },
  { address: "/workouts/heavy-fives", next: "Start the clock" },
  { address: "/timer", next: "Start the clock" },
]) {
  test(`${address} has “${next}” at the bottom of the screen`, async ({
    page,
  }) => {
    await page.goto(address);
    const button = page.getByRole("main").getByText(next, { exact: true });
    await expect(button).toBeInViewport({ ratio: 1 });
    const spaceBelow = await button.evaluate(
      (element) =>
        (document.querySelector("nav")?.getBoundingClientRect().top ??
          Infinity) - element.getBoundingClientRect().bottom,
    );
    expect(spaceBelow).toBeLessThan(20);
    expect(spaceBelow).toBeGreaterThanOrEqual(0);
  });
}

test("keeps your score while you read about it in the wiki", async ({
  page,
}) => {
  await page.clock.install();
  await page.goto("/workouts/cindy");
  await startClock(page);
  await skip(page, 60_000);
  await expect(page.getByRole("link")).toHaveCount(0);
  await page.getByRole("button", { name: "Round done" }).click();
  await skip(page, 1_200_000);
  await page.getByLabel("Extra reps").fill("12");
  await page.getByRole("link", { name: "Rx" }).click();
  await expect(page.getByRole("heading", { name: "Rx" })).toBeVisible();
  await page.goBack();
  await expect(page.getByText("1 round + 12, Rx")).toBeVisible();
  await expect(page.getByLabel("Extra reps")).toHaveValue("12");
  await page.getByRole("button", { name: "Done" }).click();
  await expect(
    page.getByRole("button", { name: "Start the clock" }),
  ).toBeVisible();
});
