import { expect, test } from "@playwright/test";

test("a platform can restyle the app by giving the roles other values", async ({
  page,
}) => {
  await page.goto("/timer");
  const button = page.getByRole("button", { name: "Start" });
  const more = page.getByRole("button", { name: "More" }).first();
  const tabs = page.getByRole("navigation");
  await expect(button).toBeVisible();

  await page.evaluate(() => {
    document.documentElement.dataset["platform"] = "test";
  });
  await page.addStyleTag({
    content: `:root[data-platform="test"] {
      --radius-button: 21px;
      --primary-fill: rgb(1 2 3);
      --control-border: none;
      --bar-fill: rgb(1 2 3 / 0.5);
      --bar-backdrop: blur(20px);
      --icon-more: "add";
    }`,
  });

  await expect(button).toHaveCSS("border-radius", "21px");
  await expect(button).toHaveCSS("background-color", "rgb(1, 2, 3)");
  await expect(more).toHaveCSS("border-top-width", "0px");
  await expect(tabs).toHaveCSS("background-color", "rgba(1, 2, 3, 0.5)");
  await expect(tabs).toHaveCSS("backdrop-filter", "blur(20px)");
  await expect(more).toHaveAccessibleName("More");
  await expect(more.locator("span")).toHaveCSS("content", '"add"', {
    pseudo: "before",
  });
});
