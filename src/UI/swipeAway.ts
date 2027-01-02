const mostPixelsOfATap = 10;
const fling = { pixels: 40, pixelsPerMillisecond: 0.5 };

/** Tells when you swipe it off the screen to either side: `Workouts/BlockView.elm`. */
class SwipeAway extends HTMLElement {
  private finger: PointerEvent | undefined;
  private distance = 0;

  private readonly touch = (event: PointerEvent): void => {
    // With a mouse you select text.
    if (
      event.isPrimary &&
      event.pointerType !== "mouse" &&
      this.distance === 0
    ) {
      this.finger = event;
    }
  };

  private readonly follow = (event: PointerEvent): void => {
    if (this.finger?.pointerId !== event.pointerId) {
      return;
    }
    const distance = event.clientX - this.finger.clientX;
    if (this.distance !== 0 || Math.abs(distance) > mostPixelsOfATap) {
      this.moveTo(distance);
    }
  };

  private readonly release = (event: PointerEvent): void => {
    if (this.finger?.pointerId !== event.pointerId) {
      return;
    }
    const far = Math.abs(this.distance);
    const speed = far / (event.timeStamp - this.finger.timeStamp);
    this.finger = undefined;
    if (
      far > this.offsetWidth / 3 ||
      (far > fling.pixels && speed > fling.pixelsPerMillisecond)
    ) {
      void this.leave();
    } else {
      void this.slideTo(0);
    }
  };

  /** Or the browser takes a fast swipe for a scroll that goes on, and the next tap only stops that. */
  private readonly keepFromScrolling = (event: TouchEvent): void => {
    if (this.distance !== 0) {
      event.preventDefault();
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
    this.addEventListener("touchmove", this.keepFromScrolling, {
      passive: false,
    });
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
    this.style.opacity = String(1 - Math.abs(distance) / this.offsetWidth);
  }
}

export function defineSwipeAway(): void {
  customElements.define("swipe-away", SwipeAway);
}
