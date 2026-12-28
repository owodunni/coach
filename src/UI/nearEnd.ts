import { scrollerAround } from "./scroller.ts";

/** How far before the end it tells, so that more rows are there before you see that they were not. */
const margin = "1500px 0px";

/** Tells once, when you come near it: `UI/RowList.elm`. */
class NearEnd extends HTMLElement {
  private observer: IntersectionObserver | undefined;

  connectedCallback(): void {
    this.observer = new IntersectionObserver(
      (entries, observer) => {
        if (entries.some(({ isIntersecting }) => isIntersecting)) {
          observer.disconnect();
          this.dispatchEvent(new Event("nearend"));
        }
      },
      // The margin only counts for the root, not for what scrolls inside it.
      { root: scrollerAround(this), rootMargin: margin },
    );
    this.observer.observe(this);
  }

  disconnectedCallback(): void {
    this.observer?.disconnect();
  }
}

export function tellNearEnd(): void {
  customElements.define("near-end", NearEnd);
}
