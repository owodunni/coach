import { expect, test } from "@playwright/test";
import { contrastOf, saveLook, themes } from "./look.ts";

test("a platform can restyle the app by giving the roles other values", async ({
  page,
}) => {
  await page.goto("/timer");
  const button = page.getByRole("button", { name: "Start" });
  const more = page.getByRole("button", { name: "More" }).first();
  const bar = page.getByRole("navigation").locator("..");
  await expect(button).toBeVisible();

  await page.evaluate(() => {
    document.documentElement.dataset["platform"] = "test";
  });
  await page.addStyleTag({
    content: `:root[data-platform="test"] {
      --radius-button: 21px;
      --primary-fill: rgb(1 2 3);
      --control-border: 3px solid;
      --bar-fill: rgb(1 2 3 / 0.5);
      --bar-backdrop: blur(20px);
      --icon-more: "add";
    }`,
  });

  await expect(button).toHaveCSS("border-radius", "21px");
  await expect(button).toHaveCSS("background-color", "rgb(1, 2, 3)");
  await expect(more).toHaveCSS("border-top-width", "3px");
  await expect(bar).toHaveCSS("background-color", "rgba(1, 2, 3, 0.5)");
  await expect(bar).toHaveCSS("backdrop-filter", "blur(20px)");
  await expect(more).toHaveAccessibleName("More");
  await expect(more.locator("span")).toHaveCSS("content", '"add"', {
    pseudo: "before",
  });
});

for (const theme of themes) {
  for (const appearance of ["light", "dark"] as const) {
    test(`the labels of buttons stand out in ${theme}, ${appearance}`, async ({
      page,
    }) => {
      await saveLook(page, { theme, appearance });
      await page.goto("/timer");
      const start = page.getByRole("button", { name: "Start the clock" });
      const chosen = page.getByRole("button", { name: "AMRAP" });
      const other = page.getByRole("button", { name: "EMOM" });
      await expect(chosen).toHaveAttribute("aria-pressed", "true");
      expect(await contrastOf(start)).toBeGreaterThan(6);
      expect(await contrastOf(chosen)).toBeGreaterThan(6);
      expect(await contrastOf(other)).toBeGreaterThan(6);
    });
  }
}
