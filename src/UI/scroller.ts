export function scrollerAround(element: Element): Element | null {
  for (let around = element.parentElement; around;) {
    if (/auto|scroll/.test(getComputedStyle(around).overflowY)) {
      return around;
    }
    around = around.parentElement;
  }
  return null;
}
