/** `index.html` has said so before anything was drawn. */
export const isOnIos = document.documentElement.dataset["platform"] === "ios";

/** What `ios.css` cannot do by itself. */
export function behaveLikeIos(): void {
  keepClearOfBar();
  // Safari only shows that something is pressed on a page that listens for touches.
  document.addEventListener("touchstart", () => undefined, { passive: true });
}

/** The bar lies over the screen and grows with what is in it, such as the running clock. */
function keepClearOfBar(): void {
  const bar = document.getElementById("bar");
  if (bar === null) {
    throw new Error("Main.elm draws no bar.");
  }
  new ResizeObserver(() => {
    document.documentElement.style.setProperty(
      "--bar-height",
      `${String(bar.offsetHeight)}px`,
    );
  }).observe(bar, { box: "border-box" });
}
