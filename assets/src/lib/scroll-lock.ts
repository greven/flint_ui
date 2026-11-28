interface LockState {
  count: number;
  overflow: string;
  paddingRight: string;
}

const locks = new Map<HTMLElement, LockState>();

function targetFor(target?: HTMLElement): HTMLElement | null {
  if (typeof document === "undefined") return null;

  return target ?? document.documentElement;
}

/**
 * Locks scroll on the page, or on a specific scrolling region. The lock is
 * reference-counted per target so nested overlays keep it locked until the last
 * holder releases it.
 *
 * Scrollbar width is compensated with inline padding on the document element so
 * the page does not shift horizontally when the scrollbar disappears.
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
  const scrollbar = element === root ? window.innerWidth - root.clientWidth : 0;

  locks.set(element, {
    count: 1,
    overflow: element.style.overflow,
    paddingRight: element.style.paddingRight,
  });

  element.style.overflow = "hidden";

  if (scrollbar > 0) {
    element.style.paddingRight = `${scrollbar}px`;
  }
}

/**
 * Releases one scroll lock. The target unlocks when its last holder releases
 * it.
 */
export function unlockScroll(target?: HTMLElement): void {
  const element = targetFor(target);
  if (!element) return;

  const state = locks.get(element);
  if (!state) return;

  state.count -= 1;

  if (state.count > 0) return;

  element.style.overflow = state.overflow;
  element.style.paddingRight = state.paddingRight;
  locks.delete(element);
}

/**
 * Drops every lock and restores every target. Intended for tests and teardown.
 */
export function resetScrollLock(): void {
  for (const [element, state] of locks) {
    element.style.overflow = state.overflow;
    element.style.paddingRight = state.paddingRight;
  }

  locks.clear();

  if (typeof document === "undefined") return;

  const root = document.documentElement;
  root.style.overflow = "";
  root.style.paddingRight = "";
}
