import type { LookIds, Ports } from "../Main.elm";

/** `index.html` has put it there, before anything was drawn. */
export function lookAtStart(): LookIds {
  const { appearance, theme } = document.documentElement.dataset;
  return { appearance: appearance ?? null, theme: theme ?? null };
}

export function connectLook(ports: Ports): void {
  ports.wearLook.subscribe((look) => {
    Object.assign(document.documentElement.dataset, look);
    try {
      localStorage.setItem("appearance", look.appearance);
      localStorage.setItem("theme", look.theme);
    } catch {
      // Without storage, or with a full one, the look lasts until the app closes.
    }
  });
}
