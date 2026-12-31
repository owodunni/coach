import { scrollerAround } from "../UI/scroller.ts";

/** Keeps a row under your finger while its star changes what is above the list: `PreferenceView.elm`. */
class HoldsPlace extends HTMLElement {
  private readonly hold = ({ target }: Event): void => {
    const star = target instanceof Element ? target.closest("button") : null;
    const row = star?.closest("li");
    const list = this.lastElementChild;
    const scroller = scrollerAround(this);
    if (!row || !(list instanceof HTMLElement) || !scroller) {
      return;
    }
    // The second tap of two would take the star back, or star the row that came up.
    list.animate({ pointerEvents: ["none", "none"] }, 400);

    const place = topOf(row);
    const moved = (): number => topOf(row) - place;
    // Elm draws in a frame that it asked for just before, and the browser paints after both.
    requestAnimationFrame(() => {
      if (!list.contains(row)) {
        return;
      }
      list.style.minHeight = "";
      scroller.scrollTop += moved();
      if (moved() >= 1) {
        // A short list has nothing to scroll to.
        const { bottom } = scroller.getBoundingClientRect();
        list.style.minHeight = `${String(bottom - topOf(list) + moved())}px`;
        scroller.scrollTop += moved();
      }
    });
  };

  connectedCallback(): void {
    this.addEventListener("click", this.hold);
  }
}

function topOf(element: Element): number {
  return element.getBoundingClientRect().top;
}

export function defineHoldsPlace(): void {
  customElements.define("holds-place", HoldsPlace);
}
