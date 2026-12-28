import { expect, test, type Page } from "@playwright/test";
import { testAccessibility } from "./accessibility.ts";
import { luminanceOf, saveLook, themes } from "./look.ts";

testAccessibility("the settings", async (page) => {
  await page.goto("/settings");
  await page.getByRole("heading", { name: "Web app" }).waitFor();
});

test("the settings and the filter have the same equipment", async ({
  page,
}) => {
  await page.goto("/settings");
  await page.getByRole("link", { name: "Equipment you have" }).click();
  await page.getByRole("button", { name: "Free weights" }).click();
  const dumbbells = page.getByRole("checkbox", { name: "Dumbbells" });
  await dumbbells.click();
  await expect(dumbbells).toBeChecked();

  await page.goto("/settings");
  const row = page.getByRole("link", { name: "Equipment you have" });
  await expect(row).toContainText("Dumbbells");

  await page.goto("/");
  await page.getByRole("button", { name: "Filters" }).click();
  await page.getByRole("button", { name: "Free weights" }).click();
  await expect(dumbbells).toBeChecked();
  await dumbbells.click();
  await expect(dumbbells).not.toBeChecked();

  await page.goto("/settings");
  await expect(row).toContainText("No equipment");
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
    "rgb(43, 44, 44)",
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

test("only a preview has the look of the platform you chose", async ({
  page,
}) => {
  await saveLook(page, { platform: "ios" });
  await page.goto("/settings");
  const bar = page.locator("#bar");
  await expect(bar).toHaveCSS("position", "static");

  await page.route("**/settings", async (route) => {
    const response = await route.fetch();
    const html = await response.text();
    await route.fulfill({
      response,
      body: html.replace("<head>", '<head><meta name="preview">'),
    });
  });
  await page.reload();
  await expect(bar).toHaveCSS("position", "fixed");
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

  testAccessibility(`the library in ${theme}`, async (page) => {
    await saveLook(page, { theme });
    await page.goto("/library");
  });

  testAccessibility(`the wiki in ${theme}`, async (page) => {
    await saveLook(page, { theme });
    await page.goto("/wiki");
  });
}
