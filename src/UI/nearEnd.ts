/** How far before the end it tells, so that more rows are there before you see that they were not. */
const margin = "1500px 0px";

/** The last thing in a list that is not all drawn yet. It tells once, when you come near it: `UI/RowList.elm`. */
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
      { root: scrollerAround(this), rootMargin: margin },
    );
    this.observer.observe(this);
  }

  disconnectedCallback(): void {
    this.observer?.disconnect();
  }
}

/** The margin only counts for the root, not for what scrolls inside it. */
function scrollerAround(element: Element): Element | null {
  for (let around = element.parentElement; around;) {
    if (/auto|scroll/.test(getComputedStyle(around).overflowY)) {
      return around;
    }
    around = around.parentElement;
  }
  return null;
}

export function tellNearEnd(): void {
  customElements.define("near-end", NearEnd);
}
