import type { ElmFlags, Ports } from "../Main.elm";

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
