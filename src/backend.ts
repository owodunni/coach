import { invoke } from "@tauri-apps/api/core";
import type { Ports } from "./Main.elm";

export function connectBackend(ports: Ports): void {
  ports.requestGreeting.subscribe((name) => {
    invoke<string>("greet", { name })
      .then(ports.greetingAnswered.send)
      .catch(() => {
        ports.greetingAnswered.send(null);
      });
  });
}
