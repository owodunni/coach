import { Channel, isTauri } from "@tauri-apps/api/core";
import type { Ports } from "../Main.elm";
import { call } from "../native.ts";

export const isOnPhone = isTauri() && navigator.userAgent.includes("Android");

/** `Phone.tla` models the order of these calls: change it with this. */
export function connectPhone(ports: Ports): void {
  let lastCall: Promise<unknown> = Promise.resolve();
  // One at a time: Tauri does not promise their order, so a late one could win.
  const inTurn = (next: () => Promise<unknown>): void => {
    // The clock goes on without the phone.
    lastCall = lastCall.then(next).catch(() => null);
  };
  const presses = { pause: ports.pausesOnPhone, resume: ports.resumesOnPhone };

  // The page before this one may have left its clock.
  inTurn(() => call("plugin:clock|stop"));
  inTurn(() =>
    call("plugin:clock|listen", {
      presses: new Channel<{
        readonly press: keyof typeof presses;
        readonly at: number;
      }>(({ press, at }) => {
        presses[press].send(at);
      }),
    }),
  );
  ports.showOnPhone.subscribe((clock) => {
    inTurn(() =>
      clock === null
        ? call("plugin:clock|stop")
        : call("plugin:clock|show", clock),
    );
  });
  ports.playTone.subscribe((tone) => {
    inTurn(() => call("plugin:clock|play", tone));
  });
}
