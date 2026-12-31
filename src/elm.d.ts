// Types for what vite-plugin-elm exports from an .elm import.
declare module "*.elm" {
  export interface ToElm<Value> {
    readonly send: (value: Value) => void;
  }

  export interface FromElm<Value> {
    readonly subscribe: (callback: (value: Value) => void) => void;
  }

  /** `Library/Storage.elm` reads them. */
  export interface Saved {
    readonly library: unknown;
    readonly own: unknown;
    readonly choices: unknown;
    readonly history: unknown;
    readonly results: unknown;
    readonly filter: unknown;
    readonly preferences: unknown;
    readonly explained: unknown;
  }

  type PortsOfServer = Pick<ElmPorts, "libraries" | "problems" | "ids">;
  export type Ports = Omit<ElmPorts, keyof PortsOfServer>;

  export const Elm: {
    readonly Main: {
      init: (options: {
        readonly flags: ElmFlags["Main"] & { readonly saved: Saved };
      }) => {
        readonly ports: Ports;
      };
    };
    /** Compiled by itself, for the server. */
    readonly Library: {
      readonly Check: {
        init: () => { readonly ports: PortsOfServer };
      };
    };
  };
}
