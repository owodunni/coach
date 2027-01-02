/**
 * You can drag it by what has `data-handle`, within the element around it: `Clock/Page.elm`.
 * Without `floating` it stays in its place.
 */
class Floats extends HTMLElement {
  static readonly observedAttributes = ["floating"];

  #x = 0;
  #y = 0;
  #finger: PointerEvent | undefined;
  readonly #room = new ResizeObserver(() => {
    this.#moveBy(0, 0);
  });

  connectedCallback(): void {
    this.addEventListener("pointerdown", this.#touch);
    this.addEventListener("pointermove", this.#follow);
    this.addEventListener("pointerup", this.#release);
    this.addEventListener("pointercancel", this.#release);
    if (this.parentElement) {
      this.#room.observe(this.parentElement);
    }
  }

  disconnectedCallback(): void {
    this.#room.disconnect();
  }

  attributeChangedCallback(): void {
    this.#x = 0;
    this.#y = 0;
    this.style.translate = "";
  }

  readonly #touch = (event: PointerEvent): void => {
    const pressed =
      event.target instanceof Element
        ? event.target.closest("[data-handle], button")
        : null;
    if (event.isPrimary && pressed?.matches("[data-handle]") === true) {
      this.#finger = event;
      this.setPointerCapture(event.pointerId);
    }
  };

  readonly #follow = (event: PointerEvent): void => {
    if (this.#finger?.pointerId === event.pointerId) {
      this.#moveBy(
        event.clientX - this.#finger.clientX,
        event.clientY - this.#finger.clientY,
      );
      this.#finger = event;
    }
  };

  readonly #release = (): void => {
    this.#finger = undefined;
  };

  #moveBy(x: number, y: number): void {
    const room = this.parentElement?.getBoundingClientRect();
    if (!room || !this.hasAttribute("floating")) {
      return;
    }
    const at = this.getBoundingClientRect();
    this.#x += Math.max(
      room.left - at.left,
      Math.min(x, room.right - at.right),
    );
    this.#y += Math.max(
      room.top - at.top,
      Math.min(y, room.bottom - at.bottom),
    );
    this.style.translate = `${String(this.#x)}px ${String(this.#y)}px`;
  }
}

export function defineFloats(): void {
  customElements.define("floats-over", Floats);
}
