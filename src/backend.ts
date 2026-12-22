import { invoke } from "@tauri-apps/api/core";
import type { Ports } from "./Main.elm";

export function connectBackend(ports: Ports): void {
  ports.requestLibrary.subscribe(() => {
    invoke("library")
      .then(ports.libraryAnswered.send)
      .catch(() => {
        ports.libraryAnswered.send(null);
      });
  });
}
