export type OverlayState = "open" | "closed";

const openOverlays: Array<{ element: HTMLElement; topLayer: boolean }> = [];

/**
 * Records an overlay as open. The last registered overlay is the topmost one.
 * Top-layer dialogs always sit above non-modal overlays.
 */
export function registerOverlay(element: HTMLElement, topLayer = true): void {
  const existing = openOverlays.find((entry) => entry.element === element);

  if (existing) {
    existing.topLayer = topLayer;
    return;
  }

  openOverlays.push({ element, topLayer });
}

/**
 * Removes an overlay from the stack when it closes or is destroyed.
 */
export function unregisterOverlay(element: HTMLElement): void {
  const index = openOverlays.findIndex((entry) => entry.element === element);
  if (index !== -1) openOverlays.splice(index, 1);
}

/**
 * Whether the overlay is the most recently opened one and should own keyboard
 * and outside-click handling. A modal dialog always outranks a non-modal
 * overlay, regardless of which opened last.
 */
export function isTopOverlay(element: HTMLElement): boolean {
  const topLayers = openOverlays.filter((entry) => entry.topLayer);

  if (topLayers.length > 0) {
    return topLayers[topLayers.length - 1]?.element === element;
  }

  return openOverlays[openOverlays.length - 1]?.element === element;
}

/**
 * Dispatches a bubbling overlay event on `element`.
 */
export function dispatchOverlayEvent(
  element: HTMLElement,
  event: string,
  detail?: Record<string, unknown>,
): void {
  element.dispatchEvent(new CustomEvent(event, { bubbles: true, detail }));
}

/**
 * Pushes the configured server events for an overlay state change. The payload
 * matches the modal and drawer contract: `{ id, open }`.
 */
export function pushStateEvents(
  element: HTMLElement,
  state: OverlayState,
  emit: boolean,
  push: (event: string, payload: Record<string, unknown>) => void,
): void {
  if (!emit) return;

  const isOpen = state === "open";
  const payload = { id: element.id, open: isOpen };
  const { openEvent, closeEvent, toggleEvent } = element.dataset;

  if (isOpen && openEvent) push(openEvent, payload);
  if (!isOpen && closeEvent) push(closeEvent, payload);
  if (toggleEvent) push(toggleEvent, payload);
}

/**
 * Remembers the element that opened an overlay, unless it is the page body or
 * already inside the overlay.
 */
export function rememberOpener(root: HTMLElement): HTMLElement | null {
  const active = document.activeElement;

  if (!(active instanceof HTMLElement)) return null;
  if (active === document.body || root.contains(active)) return null;

  return active;
}

/**
 * Restores focus to an opener when it is still connected.
 */
export function restoreOpener(opener: HTMLElement | null): void {
  if (!opener?.isConnected) return;

  try {
    opener.focus();
  } catch {
    // The element may have become unavailable between the check and the call.
  }
}

/**
 * Returns the nearest ancestor that scrolls vertically, falling back to the
 * document element.
 */
export function scrollParent(root: HTMLElement): HTMLElement {
  let node = root.parentElement;

  while (node && node !== document.documentElement) {
    const style = window.getComputedStyle(node);

    if (/(auto|scroll|overlay)/.test(style.overflowY) && node.scrollHeight > node.clientHeight) {
      return node;
    }

    node = node.parentElement;
  }

  return document.documentElement;
}
