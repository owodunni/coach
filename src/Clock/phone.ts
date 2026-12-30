import { Channel, isTauri } from "@tauri-apps/api/core";
import type { Ports } from "../Main.elm";
import { call } from "../native.ts";

export const isOnPhone = isTauri() && navigator.userAgent.includes("Android");

/** What `ClockService.kt` sends. */
type Press =
  | { readonly press: "pause" | "resume"; readonly at: number }
  | {
      readonly press: "roundDone";
      readonly at: number;
      readonly round: number;
    };

/** `Phone.tla` models the order of these calls: change it with this. */
export function connectPhone(ports: Ports): void {
  let lastCall: Promise<unknown> = Promise.resolve();
  // One at a time: Tauri does not promise their order, so a late one could win.
  const inTurn = (next: () => Promise<unknown>): void => {
    // The clock goes on without the phone.
    lastCall = lastCall.then(next).catch(() => null);
  };
  const receive = (press: Press): void => {
    switch (press.press) {
      case "pause":
        ports.pausesOnPhone.send(press.at);
        break;
      case "resume":
        ports.resumesOnPhone.send(press.at);
        break;
      case "roundDone":
        ports.roundsDoneOnPhone.send({ at: press.at, round: press.round });
        break;
    }
  };

  // The page before this one may have left its clock, over the whole screen.
  inTurn(() => call("plugin:clock|stop"));
  inTurn(() => call("plugin:bars|hide", { hidden: false }));
  inTurn(() =>
    call("plugin:clock|listen", {
      presses: new Channel<Press>(receive),
    }),
  );
  ports.showOnPhone.subscribe((clock) => {
    inTurn(() =>
      clock === null
        ? call("plugin:clock|stop")
        : call("plugin:clock|show", clock),
    );
  });
  ports.hideBars.subscribe((hidden) => {
    inTurn(() => call("plugin:bars|hide", { hidden }));
  });
  ports.playTone.subscribe((tone) => {
    inTurn(() => call("plugin:clock|play", tone));
  });
}
