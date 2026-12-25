/**
 * Runs on every platform, because a preview can switch to the look of iOS while it is open.
 * `ios.css` decides what comes of it.
 */
export function behaveLikeIos(): void {
  measureBar();
  // Safari only shows that something is pressed on a page that listens for touches.
  document.addEventListener("touchstart", () => undefined, { passive: true });
}

/** On iOS the bar lies over the screen. It grows with what is in it, such as the running clock. */
function measureBar(): void {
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
