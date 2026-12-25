import type { Ports } from "../Main.elm";

/** In a browser. The Android app does this itself, in `ClockPlugin.kt`. */
export function keepScreenOn(ports: Ports): void {
  let isTicking = false;
  let lock: WakeLockSentinel | undefined;
  let lastChange: Promise<void> = Promise.resolve();

  const change = async (): Promise<void> => {
    if (isTicking && document.visibilityState === "visible") {
      if (lock?.released !== false) {
        lock = await navigator.wakeLock.request("screen");
      }
    } else {
      await lock?.release();
    }
  };
  // One at a time, so that a clock that stops during a request still lets go.
  const follow = (): void => {
    // Refused when the battery is low, and older browsers cannot. The clock goes on.
    lastChange = lastChange.then(change).catch(() => undefined);
  };

  ports.showOnPhone.subscribe((clock) => {
    isTicking = clock !== null && clock.endsAt !== null;
    follow();
  });
  // The browser lets go of the screen whenever the app is hidden.
  document.addEventListener("visibilitychange", follow);
}
