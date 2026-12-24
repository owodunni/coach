import { Channel, invoke, isTauri } from "@tauri-apps/api/core";
import type { ClockNotification, ClockPress, Ports } from "../Main.elm";
import { tones } from "./sound.ts";

/** Not `tauri dev` on a computer, which has no notification to show the clock in. */
export const isOnPhone = isTauri() && navigator.userAgent.includes("Android");

/**
 * Lets Android show the clock and play its cues, because it slows the web app down
 * when that is not on the screen. `Phone.tla` models the order: change it with this.
 */
export function connectPhone(ports: Ports): void {
  let lastCall: Promise<unknown> = Promise.resolve();
  // One at a time: Rust runs calls at once, so a late one could win.
  const call = (command: string, args: Record<string, unknown>): void => {
    lastCall = lastCall
      .then(() => invoke(command, args))
      // The web app shows the clock also when the phone cannot.
      .catch(() => null);
  };

  // The page before this one may have left its clock.
  call("show_clock", { clock: null });
  call("listen_to_clock", {
    presses: new Channel<ClockPress>((press) => {
      ports.pressesOnPhone.send(press);
    }),
  });
  ports.showOnPhone.subscribe((notification) => {
    call("show_clock", { clock: notification && withTones(notification) });
  });
  ports.playCue.subscribe((cue) => {
    call("play_tone", { tone: tones[cue] });
  });
}

/** `ShownClock` in ClockPlugin.kt. */
function withTones(notification: ClockNotification): unknown {
  return notification.kind === "paused"
    ? notification
    : {
        ...notification,
        cues: notification.cues.map(({ at, cue }) => ({ at, ...tones[cue] })),
      };
}
