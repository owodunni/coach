import type { ElmFlags, Ports } from "../Main.elm";
import { call } from "../native.ts";

/** `index.html` has put it there, before anything was drawn. */
export function lookAtStart(): ElmFlags["Main"]["look"] {
  const { appearance, theme, platform } = document.documentElement.dataset;
  return {
    appearance: appearance ?? null,
    theme: theme ?? null,
    platform: platform ?? null,
  };
}

export function connectLook(ports: Ports): void {
  ports.wearLook.subscribe((look) => {
    Object.assign(document.documentElement.dataset, look);
    try {
      for (const [choice, id] of Object.entries(look)) {
        localStorage.setItem(choice, id);
      }
    } catch {
      // Without storage, or with a full one, the look lasts until the app closes.
    }
  });
}

/** Android would colour the icons of its bars for the phone's own light or dark mode. */
export function colourBars(ports: Ports): void {
  const phoneIsDark = matchMedia("(prefers-color-scheme: dark)");
  const follow = (): void => {
    const { appearance } = document.documentElement.dataset;
    const dark =
      appearance === "dark" || (appearance !== "light" && phoneIsDark.matches);
    void call("plugin:bars|wear", { dark });
  };

  follow();
  phoneIsDark.addEventListener("change", follow);
  // After `connectLook`, which puts on what was chosen.
  ports.wearLook.subscribe(follow);
}
