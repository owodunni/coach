const youTube = "https://www.youtube-nocookie.com";

/** What the player calls them. In any other state, such as an advertisement, it does not say where the video is. */
const states: Readonly<Record<number, string>> = {
  0: "ended",
  1: "playing",
  2: "paused",
};

interface PlayerMessage {
  readonly event?: string;
  readonly info?: unknown;
}

/**
 * A video that tells where it is: `Clock/Page.elm`. It talks to the player with the messages that
 * YouTube's own script sends, because that script could use every command of the Android app.
 */
class FollowAlong extends HTMLElement {
  readonly #frame = document.createElement("iframe");
  #state: string | undefined;
  #seconds: number | undefined;

  connectedCallback(): void {
    const address = new URL(this.getAttribute("address") ?? youTube);
    address.searchParams.set("enablejsapi", "1");
    address.searchParams.set("autoplay", "1");
    address.searchParams.set("start", this.getAttribute("starts-at") ?? "0");
    address.searchParams.set("origin", location.origin);
    this.#frame.title = this.title;
    this.#frame.className = "flex-1";
    this.#frame.allow = "autoplay; encrypted-media; fullscreen";
    this.#frame.referrerPolicy = "strict-origin-when-cross-origin";
    this.#frame.onload = (): void => {
      this.#send({ event: "listening" });
      this.#send({
        event: "command",
        func: "addEventListener",
        args: ["onError"],
      });
    };
    this.#frame.src = address.href;
    window.addEventListener("message", this.#receive);
    this.append(this.#frame);
    if (!navigator.onLine) {
      // Not while Elm is still drawing.
      queueMicrotask(() => {
        this.#fail();
      });
    }
  }

  disconnectedCallback(): void {
    window.removeEventListener("message", this.#receive);
    this.#frame.remove();
  }

  #send(message: object): void {
    this.#frame.contentWindow?.postMessage(
      JSON.stringify({ id: 1, channel: "widget", ...message }),
      youTube,
    );
  }

  readonly #receive = ({ data, origin, source }: MessageEvent): void => {
    if (
      origin !== youTube ||
      source !== this.#frame.contentWindow ||
      typeof data !== "string"
    ) {
      return;
    }
    const { event, info } = JSON.parse(data) as PlayerMessage;
    if (event === "onError") {
      this.#fail();
    } else if (event === "infoDelivery") {
      this.#follow(info as { playerState?: number; currentTime?: number });
    }
  };

  /** The player only sends what changed. */
  #follow({
    playerState,
    currentTime,
  }: {
    playerState?: number;
    currentTime?: number;
  }): void {
    if (playerState !== undefined) {
      this.#state = states[playerState];
    }
    this.#seconds = currentTime ?? this.#seconds;
    if (this.#state !== undefined && this.#seconds !== undefined) {
      this.dispatchEvent(
        new CustomEvent("videomoved", {
          detail: {
            at: Date.now(),
            seconds: this.#seconds,
            state: this.#state,
          },
        }),
      );
    }
  }

  #fail(): void {
    this.dispatchEvent(new Event("videofailed"));
  }
}

export function followVideos(): void {
  customElements.define("follow-along", FollowAlong);
}
