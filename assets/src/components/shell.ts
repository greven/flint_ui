import { FlintHook, type CommandContext, type CommandResult } from "../lib/core";
import { contracts } from "../contracts.gen";

enum Events {
  Resize = "fl:shell:resize",
  SidebarCollapse = "fl:shell:sidebar-collapse",
}

type Rail = "sidebar" | "aside";

interface DragState {
  pointerId: number;
  rail: Rail;
  handle: HTMLElement;
  startX: number;
  startSize: number;
  direction: 1 | -1;
  min: number;
  max: number;
  size: number;
}

const KEY_STEP = 16;

const DRAG_VAR: Record<Rail, string> = {
  sidebar: "--_fl-shell-sidebar-drag-size",
  aside: "--_fl-shell-aside-drag-size",
};

const MIN_VAR: Record<Rail, string> = {
  sidebar: "--fl-shell-sidebar-resize-min",
  aside: "--fl-shell-aside-resize-min",
};

const MAX_VAR: Record<Rail, string> = {
  sidebar: "--fl-shell-sidebar-resize-max",
  aside: "--fl-shell-aside-resize-max",
};

/**
 * Client half of a shell: drag and keyboard rail resizing with clamp limits and
 * reset, plus the mini-rail collapse. Dragged widths are published as private
 * CSS vars on the root, so they survive LiveView patches and never fight the
 * declarative size props.
 */
export class Shell extends FlintHook {
  static component = "shell";

  private dragState: DragState | null = null;
  private collapsed = false;
  private declarativeSizes: Record<Rail, string> = { sidebar: "", aside: "" };

  protected commands() {
    return {
      expand_sidebar: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.setCollapsed(false, context),
      collapse_sidebar: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.setCollapsed(true, context),
      toggle_sidebar: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.setCollapsed(!this.collapsed, context),
      reset_sidebar_size: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.resetSize("sidebar", context.notify),
      reset_aside_size: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.resetSize("aside", context.notify),
    };
  }

  mounted(): void {
    super.mounted();
    this.collapsed = this.el.hasAttribute("data-sidebar-collapsed");
    this.declarativeSizes = {
      sidebar: this.declarativeSize("sidebar"),
      aside: this.declarativeSize("aside"),
    };
    this.bindHandles();
  }

  updated(): void {
    super.updated();
    // The server wins on patch: re-read the bindable attr and rebind handles.
    this.collapsed = this.el.hasAttribute("data-sidebar-collapsed");
    this.bindHandles();
    this.syncDeclarativeSizes();
  }

  destroyed(): void {
    super.destroyed();
    this.endDrag();
  }

  private bindHandles(): void {
    this.refreshParts();
    this.bindPart("sidebar-resize-handle", (handle, signal) => {
      this.setupHandle(handle, "sidebar", signal);
    });
    this.bindPart("aside-resize-handle", (handle, signal) => {
      this.setupHandle(handle, "aside", signal);
    });
  }

  private setupHandle(handle: HTMLElement, rail: Rail, signal: AbortSignal): void {
    handle.addEventListener("pointerdown", (event) => this.startDrag(event, rail, handle), {
      signal,
    });
    handle.addEventListener("dblclick", () => this.resetSize(rail, true), { signal });
    handle.addEventListener("keydown", (event) => this.handleKeyDown(event, rail), { signal });
    this.syncAria(handle, rail);
  }

  private handleElement(rail: Rail): HTMLElement | null {
    return this.el.querySelector<HTMLElement>(
      `:scope > [data-part="body"] > [data-part="${rail}-resize-handle"]`,
    );
  }

  /**
   * Fingerprints the server-rendered size of a rail: the preset data hook plus
   * every inline `--fl-shell-<rail>-size*` declaration (custom lengths and
   * breakpoint maps). The hook-owned drag var uses the `--_fl-` prefix, so it
   * never appears here.
   */
  private declarativeSize(rail: Rail): string {
    const parts = [this.el.getAttribute(`data-${rail}-size`) ?? ""];
    const style = this.el.style;
    for (let i = 0; i < style.length; i++) {
      const name = style.item(i);
      if (name.startsWith(`--fl-shell-${rail}-size`)) {
        parts.push(`${name}:${style.getPropertyValue(name)}`);
      }
    }
    return parts.join("|");
  }

  /**
   * A server-driven size change is new intent: it clears the runtime drag
   * override so the declarative size applies again. Unrelated patches echo the
   * same fingerprint and leave the dragged width in place.
   */
  private syncDeclarativeSizes(): void {
    for (const rail of ["sidebar", "aside"] as Rail[]) {
      const next = this.declarativeSize(rail);
      if (next === this.declarativeSizes[rail]) continue;
      this.declarativeSizes[rail] = next;
      this.clearOwnedStyle(this.el, DRAG_VAR[rail]);
      const handle = this.handleElement(rail);
      if (handle) this.syncAria(handle, rail);
    }
  }

  private railElement(rail: Rail): HTMLElement | null {
    return this.el.querySelector<HTMLElement>(
      `:scope > [data-part="body"] > [data-part="${rail}"]`,
    );
  }

  /** +1 when the rail sits at the inline start (dragging right widens it). */
  private direction(rail: Rail): 1 | -1 {
    const position = this.el.dataset.sidebarPosition;
    if (rail === "sidebar") return position === "end" ? -1 : 1;
    if (!this.el.hasAttribute("data-sidebar")) return -1;
    return position === "end" ? 1 : -1;
  }

  /** Resolves a CSS length var to pixels through a probe that inherits the root's vars. */
  private resolveLength(property: string, fallback: number): number {
    const probe = document.createElement("div");
    probe.style.position = "absolute";
    probe.style.visibility = "hidden";
    probe.style.pointerEvents = "none";
    probe.style.width = `var(${property})`;
    this.el.appendChild(probe);
    const px = probe.getBoundingClientRect().width;
    probe.remove();
    return Number.isFinite(px) && px > 0 ? px : fallback;
  }

  private limits(rail: Rail): { min: number; max: number } {
    return {
      min: this.resolveLength(MIN_VAR[rail], 0),
      max: this.resolveLength(MAX_VAR[rail], Number.POSITIVE_INFINITY),
    };
  }

  private syncAria(handle: HTMLElement, rail: Rail): void {
    const { min, max } = this.limits(rail);
    handle.setAttribute("aria-valuemin", String(Math.round(min)));
    handle.setAttribute("aria-valuemax", Number.isFinite(max) ? String(Math.round(max)) : "");
    const railEl = this.railElement(rail);
    if (railEl) {
      handle.setAttribute(
        "aria-valuenow",
        String(Math.round(railEl.getBoundingClientRect().width)),
      );
    }
  }

  private applySize(rail: Rail, size: number): void {
    const rounded = Math.round(size);
    this.setOwnedStyle(this.el, DRAG_VAR[rail], `${rounded}px`);
    this.handleElement(rail)?.setAttribute("aria-valuenow", String(rounded));
  }

  private startDrag(event: PointerEvent, rail: Rail, handle: HTMLElement): void {
    if (event.button !== 0 || this.dragState) return;
    const railEl = this.railElement(rail);
    if (!railEl) return;
    event.preventDefault();

    const { min, max } = this.limits(rail);
    const startSize = railEl.getBoundingClientRect().width;
    this.dragState = {
      pointerId: event.pointerId,
      rail,
      handle,
      startX: event.clientX,
      startSize,
      direction: this.direction(rail),
      min,
      max,
      size: startSize,
    };

    handle.setPointerCapture(event.pointerId);
    this.setOwnedAttribute(this.el, "data-dragging", "");
    window.addEventListener("pointermove", this.handlePointerMove);
    window.addEventListener("pointerup", this.handlePointerUp);
    window.addEventListener("pointercancel", this.handlePointerUp);
  }

  private handlePointerMove = (event: PointerEvent): void => {
    const drag = this.dragState;
    if (!drag || event.pointerId !== drag.pointerId) return;
    const delta = (event.clientX - drag.startX) * drag.direction;
    drag.size = Math.min(drag.max, Math.max(drag.min, drag.startSize + delta));
    this.applySize(drag.rail, drag.size);
  };

  private handlePointerUp = (event: PointerEvent): void => {
    const drag = this.dragState;
    if (!drag || event.pointerId !== drag.pointerId) return;
    this.endDrag();
    this.emitResize(drag.rail, drag.size, true);
  };

  private endDrag(): void {
    const drag = this.dragState;
    if (!drag) return;
    this.dragState = null;
    window.removeEventListener("pointermove", this.handlePointerMove);
    window.removeEventListener("pointerup", this.handlePointerUp);
    window.removeEventListener("pointercancel", this.handlePointerUp);
    this.clearOwnedAttribute(this.el, "data-dragging");
    if (drag.handle.hasPointerCapture(drag.pointerId)) {
      drag.handle.releasePointerCapture(drag.pointerId);
    }
  }

  private handleKeyDown(event: KeyboardEvent, rail: Rail): void {
    if (event.key === "Enter") {
      event.preventDefault();
      this.resetSize(rail, true);
      return;
    }

    const direction = this.direction(rail);
    let delta = 0;
    if (event.key === "ArrowLeft") delta = -KEY_STEP * direction;
    else if (event.key === "ArrowRight") delta = KEY_STEP * direction;
    else return;

    const railEl = this.railElement(rail);
    if (!railEl) return;
    event.preventDefault();
    const { min, max } = this.limits(rail);
    const current = railEl.getBoundingClientRect().width;
    const size = Math.min(max, Math.max(min, current + delta));
    this.applySize(rail, size);
    this.emitResize(rail, size, true);
  }

  /** Clears the dragged width so the declarative size applies again. */
  private resetSize(rail: Rail, notify: boolean): CommandResult {
    this.clearOwnedStyle(this.el, DRAG_VAR[rail]);
    const railEl = this.railElement(rail);
    const size = railEl ? railEl.getBoundingClientRect().width : 0;
    const handle = this.handleElement(rail);
    if (handle) this.syncAria(handle, rail);
    this.emitResize(rail, size, notify);
    return { ok: true, result: { size: Math.round(size) } };
  }

  private emitResize(rail: Rail, size: number, notify: boolean): void {
    const rounded = Math.round(size);
    this.el.dispatchEvent(
      new CustomEvent(Events.Resize, { bubbles: true, detail: { rail, size: rounded } }),
    );
    if (!notify) return;
    const callbacks = contracts.shell.callbacks;
    const dataset = this.el.dataset;
    const event =
      rail === "sidebar"
        ? dataset[callbacks.on_sidebar_resize]
        : dataset[callbacks.on_aside_resize];
    if (event) this.pushEvent(event, { id: this.el.id, size: rounded });
  }

  private setCollapsed(collapsed: boolean, context: CommandContext): CommandResult {
    if (collapsed === this.collapsed) return { ok: true, result: { collapsed } };
    this.collapsed = collapsed;

    if (collapsed) {
      this.js().setAttribute(this.el, "data-sidebar-collapsed", "");
    } else {
      this.js().removeAttribute(this.el, "data-sidebar-collapsed");
    }

    this.el.dispatchEvent(
      new CustomEvent(Events.SidebarCollapse, { bubbles: true, detail: { collapsed } }),
    );

    if (context.notify) {
      const event = this.el.dataset[contracts.shell.callbacks.on_sidebar_collapse];
      if (event) this.pushEvent(event, { id: this.el.id, collapsed });
    }

    return { ok: true, result: { collapsed } };
  }
}
