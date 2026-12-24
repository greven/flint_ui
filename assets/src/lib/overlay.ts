export type OverlayState = "open" | "closed";

const openOverlays: Array<{ element: HTMLElement; topLayer: boolean }> = [];

/** Records an overlay as open; top-layer entries outrank non-modal ones. */
export function registerOverlay(element: HTMLElement, topLayer = true): void {
  const existing = openOverlays.find((entry) => entry.element === element);

  if (existing) {
    existing.topLayer = topLayer;
    return;
  }

  openOverlays.push({ element, topLayer });
}

/** Removes an overlay from the stack. */
export function unregisterOverlay(element: HTMLElement): void {
  const index = openOverlays.findIndex((entry) => entry.element === element);
  if (index !== -1) openOverlays.splice(index, 1);
}

/** Whether the overlay owns keyboard/outside-click handling; top-layer outranks non-modal. */
export function isTopOverlay(element: HTMLElement): boolean {
  const topLayers = openOverlays.filter((entry) => entry.topLayer);

  if (topLayers.length > 0) {
    return topLayers[topLayers.length - 1]?.element === element;
  }

  return openOverlays[openOverlays.length - 1]?.element === element;
}

export function dispatchOverlayEvent(
  element: HTMLElement,
  event: string,
  detail?: Record<string, unknown>,
): void {
  element.dispatchEvent(new CustomEvent(event, { bubbles: true, detail }));
}

/** Pushes configured server events; payload matches the modal/drawer `{ id, open }` contract. */
export function pushStateEvents(
  element: HTMLElement,
  state: OverlayState,
  emit: boolean,
  push: (event: string, payload: Record<string, unknown>) => void,
  callbacks: { on_open: string; on_close: string; on_toggle: string },
): void {
  if (!emit) return;

  const isOpen = state === "open";
  const payload = { id: element.id, open: isOpen };
  const dataset = element.dataset;
  const onOpen = dataset[callbacks.on_open];
  const onClose = dataset[callbacks.on_close];
  const onToggle = dataset[callbacks.on_toggle];

  if (isOpen && onOpen) push(onOpen, payload);
  if (!isOpen && onClose) push(onClose, payload);
  if (onToggle) push(onToggle, payload);
}

/** Returns the opener, unless it is the body or already inside the overlay. */
export function rememberOpener(root: HTMLElement): HTMLElement | null {
  const active = document.activeElement;

  if (!(active instanceof HTMLElement)) return null;
  if (active === document.body || root.contains(active)) return null;

  return active;
}

export function restoreOpener(opener: HTMLElement | null): void {
  if (!opener?.isConnected) return;

  try {
    opener.focus();
  } catch {
    // The element may have become unavailable between the check and the call.
  }
}

/** Nearest vertically scrolling ancestor, or the document element. */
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
