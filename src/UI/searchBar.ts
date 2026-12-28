import { scrollerAround } from "./scroller.ts";

/** When you type far down a list, scrolls back to its start: `UI/Screen.elm`. */
class SearchBar extends HTMLElement {
  private readonly showFirstFound = (): void => {
    const scroller = scrollerAround(this);
    const title = this.previousElementSibling;
    if (!scroller || !title) {
      return;
    }
    const titleEnd =
      title.getBoundingClientRect().bottom -
      scroller.getBoundingClientRect().top;
    const barTop = parseFloat(getComputedStyle(this).top);
    scroller.scrollTop += Math.min(0, titleEnd - barTop);
  };

  connectedCallback(): void {
    // Capture, because Elm stops the event at the field.
    this.addEventListener("input", this.showFirstFound, { capture: true });
  }
}

export function defineSearchBar(): void {
  customElements.define("search-bar", SearchBar);
}
