/** Android keeps the app alive for days, and a browser its tab. */
export function onComeBack(act: () => void): void {
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") {
      act();
    }
  });
}
