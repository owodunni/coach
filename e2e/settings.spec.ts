import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { luminanceOf, saveLook, themes } from "./look.ts";

test("shows which commit is running", async ({ page }) => {
  await page.goto("/");
  await page.getByRole("link", { name: "Settings" }).click();
  await expect(page.getByRole("heading", { name: "Web app" })).toBeVisible();
  await expect(
    page.getByRole("link", { name: /^[0-9a-f]{7}$/ }),
  ).toHaveAttribute("href", /\/coach\/commit\/[0-9a-f]{40}$/);
  await expect(page.getByRole("heading", { name: "Android app" })).toBeHidden();
});

testAccessibility("the settings", async (page) => {
  await page.goto("/settings");
  await page.getByRole("heading", { name: "Web app" }).waitFor();
});

async function expectSurface(
  page: Page,
  appearance: "light" | "dark",
): Promise<void> {
  await expect
    .poll(async () =>
      (await luminanceOf(page.locator("body"), "background-color")) > 0.5
        ? "light"
        : "dark",
    )
    .toBe(appearance);
}

test("remembers whether you chose light or dark", async ({ page }) => {
  await page.emulateMedia({ colorScheme: "light" });
  await page.goto("/settings");
  const followSystem = page.getByRole("button", { name: "Follow system" });
  const dark = page.getByRole("button", { name: "Dark" });
  await expect(followSystem).toHaveAttribute("aria-pressed", "true");
  await expect(page.locator("html")).toHaveCSS("color-scheme", "light dark");

  await dark.click();
  await expect(dark).toHaveAttribute("aria-pressed", "true");
  await expect(followSystem).toHaveAttribute("aria-pressed", "false");
  await expect(page.locator("html")).toHaveCSS("color-scheme", "dark");
  await expectSurface(page, "dark");

  await page.reload();
  await expect(dark).toHaveAttribute("aria-pressed", "true");
  await expectSurface(page, "dark");
});

test("follows the system while the app is open, unless you chose", async ({
  page,
}) => {
  await page.emulateMedia({ colorScheme: "light" });
  await page.goto("/settings");
  await expectSurface(page, "light");
  await page.emulateMedia({ colorScheme: "dark" });
  await expectSurface(page, "dark");

  const light = page.getByRole("button", { name: "Light" });
  await light.click();
  await expect(light).toHaveAttribute("aria-pressed", "true");
  await expectSurface(page, "light");
  await page.getByRole("button", { name: "Follow system" }).click();
  await expectSurface(page, "dark");
});

test("remembers the theme you chose", async ({ page }) => {
  await page.emulateMedia({ colorScheme: "light" });
  await page.goto("/settings");
  await expect(
    page.getByRole("group", { name: "Theme · Green" }),
  ).toBeVisible();

  await page.getByRole("button", { name: "Mono" }).click();
  const group = page.getByRole("group", { name: "Theme · Mono" });
  await expect(
    group.getByRole("button", { pressed: true }),
  ).toHaveAccessibleName("Mono");

  await page.reload();
  await expect(group).toBeVisible();
  await page.goto("/timer");
  await expect(page.getByRole("button", { name: "Start the clock" })).toHaveCSS(
    "background-color",
    "rgb(43, 47, 45)",
  );
});

test("has your colours before the app itself starts", async ({ page }) => {
  await page.emulateMedia({ colorScheme: "light" });
  await saveLook(page, { appearance: "dark", theme: "blue" });
  await page.route("**/*.js", (route) => route.abort());
  await page.goto("/");
  await expect(page.locator("html")).toHaveAttribute("data-theme", "blue");
  await expectSurface(page, "dark");
});

test("looks as it does the first time when what was saved is unknown", async ({
  page,
}) => {
  await page.emulateMedia({ colorScheme: "light" });
  await saveLook(page, { appearance: "sepia", theme: "plaid" });
  await page.goto("/settings");
  await expect(
    page.getByRole("button", { name: "Follow system" }),
  ).toHaveAttribute("aria-pressed", "true");
  await expect(
    page.getByRole("group", { name: "Theme · Green" }),
  ).toBeVisible();
  await expectSurface(page, "light");
});

test("changes its look without storage too", async ({ page }) => {
  await page.addInitScript(() => {
    Object.defineProperty(window, "localStorage", {
      get: () => {
        throw new Error("no storage");
      },
    });
  });
  await page.emulateMedia({ colorScheme: "light" });
  await page.goto("/settings");
  await page.getByRole("button", { name: "Dark" }).click();
  await page.getByRole("button", { name: "Violet" }).click();
  await expect(
    page.getByRole("group", { name: "Theme · Violet" }),
  ).toBeVisible();
  await expect(page.locator("html")).toHaveCSS("color-scheme", "dark");
});

for (const theme of themes) {
  testAccessibility(`the settings in ${theme}`, async (page) => {
    await saveLook(page, { theme });
    await page.goto("/settings");
    await page.getByRole("heading", { name: "Web app" }).waitFor();
  });

  testAccessibility(`the timer in ${theme}`, async (page) => {
    await saveLook(page, { theme });
    await page.goto("/timer");
  });

  testAccessibility(`the wiki in ${theme}`, async (page) => {
    await saveLook(page, { theme });
    await page.goto("/wiki");
  });
}
