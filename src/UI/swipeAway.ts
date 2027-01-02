/** Less than this is a tap with a finger that is not quite still. */
const slop = 10;

/** In pixels, and in pixels per millisecond. */
const fling = { distance: 40, speed: 0.5 };

/** Tells when you swipe it off the screen to either side: `Workouts/BlockView.elm`. */
class SwipeAway extends HTMLElement {
  private finger: { id: number; x: number; at: number } | undefined;
  private distance = 0;

  private readonly touch = (event: PointerEvent): void => {
    // With a mouse you select text.
    if (event.isPrimary && event.pointerType !== "mouse") {
      this.finger = {
        id: event.pointerId,
        x: event.clientX,
        at: event.timeStamp,
      };
    }
  };

  private readonly follow = (event: PointerEvent): void => {
    if (this.finger?.id !== event.pointerId) {
      return;
    }
    const distance = event.clientX - this.finger.x;
    if (this.distance !== 0 || Math.abs(distance) > slop) {
      this.moveTo(distance);
    }
  };

  private readonly release = (event: PointerEvent): void => {
    if (this.finger?.id !== event.pointerId) {
      return;
    }
    const far = Math.abs(this.distance);
    const speed = far / (event.timeStamp - this.finger.at);
    this.finger = undefined;
    if (
      far > this.offsetWidth / 3 ||
      (far > fling.distance && speed > fling.speed)
    ) {
      void this.leave();
    } else {
      void this.slideTo(0);
    }
  };

  /** The browser scrolls instead, or the phone goes back. */
  private readonly cancel = (): void => {
    this.finger = undefined;
    void this.slideTo(0);
  };

  connectedCallback(): void {
    this.style.touchAction = "pan-y pinch-zoom";
    this.addEventListener("pointerdown", this.touch);
    this.addEventListener("pointermove", this.follow);
    this.addEventListener("pointerup", this.release);
    this.addEventListener("pointercancel", this.cancel);
  }

  private async leave(): Promise<void> {
    await this.slideTo(Math.sign(this.distance) * window.innerWidth);
    if (!this.isConnected) {
      return;
    }
    this.dispatchEvent(new Event("swipedaway"));
    // Elm draws in the next frame, and can use this element for the card that comes in its place.
    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        this.moveTo(0);
      });
    });
  }

  private async slideTo(distance: number): Promise<void> {
    const { transform, opacity } = getComputedStyle(this);
    this.moveTo(distance);
    const { matches: isStill } = matchMedia("(prefers-reduced-motion: reduce)");
    await this.animate([{ transform, opacity }, {}], {
      duration: isStill ? 0 : 150,
      easing: "ease-out",
    }).finished;
  }

  private moveTo(distance: number): void {
    this.distance = distance;
    this.style.transform =
      distance === 0 ? "" : `translateX(${String(distance)}px)`;
    this.style.opacity =
      distance === 0
        ? ""
        : String(Math.max(0, 1 - Math.abs(distance) / this.offsetWidth));
  }
}

export function defineSwipeAway(): void {
  customElements.define("swipe-away", SwipeAway);
}
