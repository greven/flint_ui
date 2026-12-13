interface LockState {
  count: number;
  overflow: string;
  paddingRight: string;
  scrollY?: number;
}

const locks = new Map<HTMLElement, LockState>();

let touchGuard: ((event: TouchEvent) => void) | null = null;

function targetFor(target?: HTMLElement): HTMLElement | null {
  if (typeof document === "undefined") return null;

  const element = target ?? document.documentElement;

  // `body` scrolls the viewport, so lock it through the root element.
  return element === document.body ? document.documentElement : element;
}

// Gestures that start inside a scrollable region (the drawer body) must keep working.
function allowsScroll(target: EventTarget | null): boolean {
  let node = target instanceof Element ? target : null;

  while (node && node !== document.documentElement) {
    const style = window.getComputedStyle(node);
    const scrollsY =
      /(auto|scroll|overlay)/.test(style.overflowY) && node.scrollHeight > node.clientHeight;
    const scrollsX =
      /(auto|scroll|overlay)/.test(style.overflowX) && node.scrollWidth > node.clientWidth;

    if (scrollsY || scrollsX) return true;

    node = node.parentElement;
  }

  return false;
}

// iOS Safari rubber-bands the document even with `overflow: hidden` on the root, so a
// document lock also cancels single-finger pans outside scrollable regions. Keeps pinch-zoom.
function lockTouch(): void {
  if (touchGuard) return;

  touchGuard = (event: TouchEvent) => {
    if (event.touches.length > 1) return;
    if (allowsScroll(event.target)) return;

    event.preventDefault();
  };

  document.addEventListener("touchmove", touchGuard, { passive: false });
}

function unlockTouch(): void {
  if (!touchGuard) return;

  document.removeEventListener("touchmove", touchGuard);
  touchGuard = null;
}

/**
 * Reference-counted scroll lock per target; compensates scrollbar width on the root.
 *
 * The root keeps its scroll position and layout, so sticky headers stay in place.
 */
export function lockScroll(target?: HTMLElement): void {
  const element = targetFor(target);
  if (!element) return;

  const existing = locks.get(element);

  if (existing) {
    existing.count += 1;
    return;
  }

  const root = document.documentElement;
  const isDocument = element === root;
  const scrollbar = isDocument ? window.innerWidth - root.clientWidth : 0;

  locks.set(element, {
    count: 1,
    overflow: element.style.overflow,
    paddingRight: element.style.paddingRight,
    scrollY: isDocument ? window.scrollY : undefined,
  });

  element.style.overflow = "hidden";

  if (scrollbar > 0) {
    element.style.paddingRight = `${scrollbar}px`;
  }

  if (isDocument) lockTouch();
}

function restore(element: HTMLElement, state: LockState): void {
  element.style.overflow = state.overflow;
  element.style.paddingRight = state.paddingRight;

  if (state.scrollY === undefined) return;

  unlockTouch();

  if (state.scrollY) window.scrollTo(0, state.scrollY);
}

/** Releases one lock; the target unlocks when the last holder releases. */
export function unlockScroll(target?: HTMLElement): void {
  const element = targetFor(target);
  if (!element) return;

  const state = locks.get(element);
  if (!state) return;

  state.count -= 1;

  if (state.count > 0) return;

  restore(element, state);
  locks.delete(element);
}

/** Restores every target. Intended for tests and teardown. */
export function resetScrollLock(): void {
  for (const [element, state] of locks) {
    restore(element, state);
  }

  locks.clear();
  unlockTouch();
}
