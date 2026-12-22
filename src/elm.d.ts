// Types for what vite-plugin-elm exports from an .elm import.
declare module "*.elm" {
  export interface Ports {
    readonly requestGreeting: {
      subscribe: (callback: (name: string) => void) => void;
    };
    readonly greetingAnswered: {
      send: (greeting: string | null) => void;
    };
  }

  export const Elm: {
    readonly Main: {
      init: (options: { readonly node: HTMLElement | null }) => {
        readonly ports: Ports;
      };
    };
  };
}
