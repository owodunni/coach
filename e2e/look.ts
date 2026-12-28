import type { Locator, Page } from "@playwright/test";

export const themes = [
  "green",
  "blue",
  "violet",
  "orange",
  "teal",
  "gold",
  "mono",
] as const;

/** As if it was chosen in the settings the last time the app was open. */
export async function saveLook(
  page: Page,
  look: {
    readonly appearance?: string;
    readonly theme?: string;
    readonly platform?: string;
  },
): Promise<void> {
  await page.addInitScript((saved) => {
    for (const [choice, id] of Object.entries(saved)) {
      localStorage.setItem(choice, id);
    }
  }, look);
}

/** From 0 for black to 1 for white, as WCAG defines it. */
export async function luminanceOf(
  element: Locator,
  property: "color" | "background-color",
): Promise<number> {
  return element.evaluate((node, name) => {
    // A canvas turns every way to write a colour into red, green and blue.
    const context = document.createElement("canvas").getContext("2d");
    if (context === null) {
      throw new Error("This browser has no canvas.");
    }
    context.fillStyle = getComputedStyle(node).getPropertyValue(name);
    context.fillRect(0, 0, 1, 1);
    const [red = 0, green = 0, blue = 0] = Array.from(
      context.getImageData(0, 0, 1, 1).data,
      (value) => {
        const share = value / 255;
        return share <= 0.04045
          ? share / 12.92
          : ((share + 0.055) / 1.055) ** 2.4;
      },
    );
    return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
  }, property);
}

export async function contrastOf(element: Locator): Promise<number> {
  const text = await luminanceOf(element, "color");
  const painted = element.locator("xpath=ancestor-or-self::*");
  const fills = await painted.evaluateAll((nodes) =>
    nodes.map((node) => getComputedStyle(node).backgroundColor),
  );
  const fill = await luminanceOf(
    painted.nth(fills.findLastIndex((color) => color !== "rgba(0, 0, 0, 0)")),
    "background-color",
  );
  return (Math.max(text, fill) + 0.05) / (Math.min(text, fill) + 0.05);
}
