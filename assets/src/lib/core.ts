import { ViewHook } from "phoenix_live_view";

export abstract class FlintHook extends ViewHook {
  parts = {} as Record<string, HTMLElement>;

  mounted() {
    this.refreshParts();
  }

  /** Re-reads `[data-part]` elements; call from `updated/0` after server patches. */
  refreshParts(): Record<string, HTMLElement> {
    this.parts = getParts(this.el);
    return this.parts;
  }
}

/** Collects `[data-part]` descendants keyed by part name. */
export function getParts(el: HTMLElement): Record<string, HTMLElement> {
  const parts: Record<string, HTMLElement> = {};
  el.querySelectorAll("[data-part]").forEach((partEl) => {
    const partName = partEl.getAttribute("data-part");
    if (partName) {
      parts[partName] = partEl as HTMLElement;
    }
  });
  return parts;
}
