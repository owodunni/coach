import { Channel, invoke, isTauri } from "@tauri-apps/api/core";
import type { Ports } from "../Main.elm";
import { tones } from "./sound.ts";

export const isOnPhone = isTauri() && navigator.userAgent.includes("Android");

/** `Phone.tla` models the order of these calls: change it with this. */
export function connectPhone(ports: Ports): void {
  let lastCall: Promise<unknown> = Promise.resolve();
  // One at a time: Tauri does not promise their order, so a late one could win.
  const call = (command: string, args?: Record<string, unknown>): void => {
    lastCall = lastCall
      .then(() => invoke(`plugin:clock|${command}`, args))
      // The clock goes on without the phone.
      .catch(() => null);
  };
  const presses = { pause: ports.pausesOnPhone, resume: ports.resumesOnPhone };

  // The page before this one may have left its clock.
  call("stop");
  call("listen", {
    presses: new Channel<{
      readonly press: keyof typeof presses;
      readonly at: number;
    }>(({ press, at }) => {
      presses[press].send(at);
    }),
  });
  ports.showOnPhone.subscribe((clock) => {
    if (clock === null) {
      call("stop");
    } else {
      const cues = clock.cues.map(({ at, cue }) => ({ at, tone: tones[cue] }));
      call("show", { ...clock, cues });
    }
  });
  ports.playCue.subscribe((cue) => {
    call("play", { ...tones[cue] });
  });
}
