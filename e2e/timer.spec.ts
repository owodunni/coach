import { expect, test } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { skip } from "./clockTime.ts";

test("runs a timer you set yourself", async ({ page }) => {
  await page.clock.install();
  await page.goto("/timer");
  await page.getByRole("button", { name: "EMOM" }).click();
  await page
    .getByRole("group", { name: "Rounds" })
    .getByRole("button", { name: "More" })
    .click();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 12_000);
  await expect(page.getByText("11 rounds left")).toBeVisible();
});

test("rests after a round that you say is done", async ({ page }) => {
  await page.clock.install();
  await page.goto("/timer");
  await page.getByRole("button", { name: "Rounds with rest" }).click();
  await page.getByRole("button", { name: "Start the clock" }).click();
  await skip(page, 30_000);
  await page.getByRole("button", { name: "Round done" }).click();
  await expect(page.getByRole("heading", { name: "Rest" })).toBeVisible();
  await expect(page.getByText("4 rounds left")).toBeVisible();
  await skip(page, 90_000);
  await expect(page.getByRole("heading", { name: "Work" })).toBeVisible();
});

test("what you do next is at the bottom of the screen", async ({ page }) => {
  for (const address of [
    "/timer",
    "/workouts/cindy",
    "/workouts/heavy-fives",
  ]) {
    await page.goto(address);
    const start = page.getByRole("button", { name: "Start the clock" });
    await expect(start).toBeInViewport({ ratio: 1 });
    const spaceBelow = await start.evaluate(
      (button) =>
        (document.querySelector("nav")?.getBoundingClientRect().top ??
          window.innerHeight) - button.getBoundingClientRect().bottom,
    );
    expect(spaceBelow).toBeLessThan(20);
    expect(spaceBelow).toBeGreaterThanOrEqual(0);
  }
});

testAccessibility("the timer", async (page) => {
  await page.goto("/timer");
});
