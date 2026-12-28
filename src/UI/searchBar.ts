import { scrollerAround } from "./scroller.ts";

/** When you type far down a list, scrolls back to where the bar just stays at the top: `UI/Screen.elm`. */
class SearchBar extends HTMLElement {
  private readonly showFirstFound = (): void => {
    const scroller = scrollerAround(this);
    const title = this.previousElementSibling;
    if (!scroller || !title) {
      return;
    }
    const titleEnd =
      title.getBoundingClientRect().bottom -
      scroller.getBoundingClientRect().top +
      scroller.scrollTop;
    const barStays = titleEnd - parseFloat(getComputedStyle(this).top);
    scroller.scrollTop = Math.min(scroller.scrollTop, barStays);
  };

  connectedCallback(): void {
    // On the way down, because Elm stops the event at the field.
    this.addEventListener("input", this.showFirstFound, { capture: true });
  }

  disconnectedCallback(): void {
    this.removeEventListener("input", this.showFirstFound, { capture: true });
  }
}

export function defineSearchBar(): void {
  customElements.define("search-bar", SearchBar);
}
