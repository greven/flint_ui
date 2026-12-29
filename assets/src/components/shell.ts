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

/** Max-width media per collapse breakpoint, mirroring the generated CSS. */
const BREAKPOINTS: Record<string, string> = {
  sm: "39.999rem",
  md: "47.999rem",
  lg: "63.999rem",
  xl: "79.999rem",
  "2xl": "95.999rem",
};

const RAIL_VARS: Record<Rail, { drag: string; min: string; max: string }> = {
  sidebar: {
    drag: "--_fl-shell-sidebar-drag-size",
    min: "--fl-shell-sidebar-resize-min",
    max: "--fl-shell-sidebar-resize-max",
  },
  aside: {
    drag: "--_fl-shell-aside-drag-size",
    min: "--fl-shell-aside-resize-min",
    max: "--fl-shell-aside-resize-max",
  },
};

/**
 * Client half of a shell: drag and keyboard rail resizing with clamp limits and
 * reset, plus the mini-rail collapse. Dragged widths are published as private
 * CSS vars on the root, so they survive LiveView patches and never fight the
 * declarative size props. The mini rail writes `data-sidebar-collapsed` with
 * plain DOM APIs — LiveView treats attributes written through JS commands as
 * sticky and re-applies them after every patch, which would let a client
 * toggle override the server-bound `sidebar_collapsed` forever. In `mini`
 * collapse mode the hook also sets the attribute below the collapse breakpoint
 * (tracked with matchMedia), so rail content renders its icon-only form while
 * the mode keeps the rail in flow.
 */
export class Shell extends FlintHook {
  static component = "shell";

  private dragState: DragState | null = null;
  /** The last server-rendered baseline; a change between patches is new server intent. */
  private serverCollapsed = false;
  /** Client command override; null follows the server baseline and the responsive mini rail. */
  private manualOverride: boolean | null = null;
  /** Mini mode below the collapse breakpoint keeps the rail in flow, collapsed. */
  private responsiveMini = false;
  private media: MediaQueryList | null = null;
  private lastMode: string | null = null;
  private lastCollapse: string | null = null;
  private declarativeSizes: Record<Rail, string> = { sidebar: "", aside: "" };
  private collapseTimer: number | null = null;

  protected commands() {
    return {
      expand_sidebar: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.setManualOverride(false, context),
      collapse_sidebar: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.setManualOverride(true, context),
      toggle_sidebar: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.setManualOverride(!this.effectiveCollapsed(), context),
      reset_sidebar_size: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.resetSize("sidebar", context.notify),
      reset_aside_size: (_payload: Record<string, unknown>, context: CommandContext) =>
        this.resetSize("aside", context.notify),
    };
  }

  mounted(): void {
    super.mounted();
    this.serverCollapsed = this.el.hasAttribute("data-sidebar-collapsed");
    this.declarativeSizes = {
      sidebar: this.declarativeSize("sidebar"),
      aside: this.declarativeSize("aside"),
    };
    this.setupMedia();
    this.el.addEventListener("transitionend", this.handleTransitionEnd);
    this.applyCollapsed();
    this.bindHandles();
  }

  updated(): void {
    super.updated();
    this.setupMedia();
    this.syncCollapsed();
    this.bindHandles();
    this.syncDeclarativeSizes();
  }

  destroyed(): void {
    super.destroyed();
    this.media?.removeEventListener("change", this.handleMediaChange);
    this.media = null;
    this.el.removeEventListener("transitionend", this.handleTransitionEnd);
    this.clearCollapseTransition();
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
      this.clearOwnedStyle(this.el, RAIL_VARS[rail].drag);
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
      min: this.resolveLength(RAIL_VARS[rail].min, 0),
      max: this.resolveLength(RAIL_VARS[rail].max, Number.POSITIVE_INFINITY),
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
    this.setOwnedStyle(this.el, RAIL_VARS[rail].drag, `${rounded}px`);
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
    this.clearOwnedStyle(this.el, RAIL_VARS[rail].drag);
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

  /**
   * Reconciles the mini rail with the server after a patch. Plain DOM writes
   * leave the server-rendered attribute in the DOM, so a changed baseline is
   * new server intent and wins, clearing any manual override; an echo patch
   * that wiped a client-driven collapse restores the client state instead.
   * The responsive mini rail (mini mode below the breakpoint) rides on top.
   */
  private syncCollapsed(): void {
    const baseline = this.el.hasAttribute("data-sidebar-collapsed");
    if (baseline !== this.serverCollapsed) {
      this.serverCollapsed = baseline;
      this.manualOverride = null;
    }
    this.applyCollapsed();
  }

  /** The visible collapse state: manual override, else server baseline or responsive mini. */
  private effectiveCollapsed(): boolean {
    return this.manualOverride ?? (this.serverCollapsed || this.responsiveMini);
  }

  private applyCollapsed(): void {
    const collapsed = this.effectiveCollapsed();
    if (collapsed !== this.el.hasAttribute("data-sidebar-collapsed")) {
      if (collapsed) {
        this.el.setAttribute("data-sidebar-collapsed", "");
      } else {
        this.el.removeAttribute("data-sidebar-collapsed");
      }
      this.trackCollapseTransition();
    }
    this.syncMiniToggle(collapsed);
  }

  /**
   * Marks the column animation so the CSS keeps the panel's regions at their
   * expanded layout width and the panel wipes them instead of reflowing them.
   * The mark clears when the grid transition ends, with a timeout fallback for
   * interrupted or reduced-motion transitions.
   */
  private trackCollapseTransition(): void {
    this.el.setAttribute("data-sidebar-transitioning", "");
    if (this.collapseTimer !== null) window.clearTimeout(this.collapseTimer);
    this.collapseTimer = window.setTimeout(() => this.clearCollapseTransition(), 600);
  }

  private clearCollapseTransition(): void {
    this.el.removeAttribute("data-sidebar-transitioning");
    if (this.collapseTimer !== null) {
      window.clearTimeout(this.collapseTimer);
      this.collapseTimer = null;
    }
  }

  private handleTransitionEnd = (event: TransitionEvent): void => {
    if (event.propertyName === "grid-template-columns") this.clearCollapseTransition();
  };

  /**
   * Swaps the glyph of an optional mini-rail toggle button inside the shell
   * (marked with data-shell-mini-toggle) to match the visible state. The
   * button carries both icon classes in data-icon-collapsed/expanded so the
   * hook stays icon-set agnostic; patches reset the class and this re-applies.
   */
  private syncMiniToggle(collapsed: boolean): void {
    const button = this.el.querySelector<HTMLElement>("[data-shell-mini-toggle]");
    const icon = button?.querySelector<HTMLElement>("[data-shell-mini-icon]");
    if (!button || !icon) return;

    const next = collapsed ? button.dataset.iconCollapsed : button.dataset.iconExpanded;
    const prev = collapsed ? button.dataset.iconExpanded : button.dataset.iconCollapsed;
    if (next && prev && next !== prev) {
      icon.classList.remove(prev);
      icon.classList.add(next);
    }
    button.setAttribute("aria-pressed", String(collapsed));
  }

  /**
   * Mini mode below the collapse breakpoint keeps the sidebar in flow as a
   * mini rail, so the root carries `data-sidebar-collapsed` for rail content
   * to render its icon-only form. A mode or breakpoint change resets any
   * manual toggle override, so the mode radio stays the single source of truth.
   */
  private setupMedia(): void {
    this.media?.removeEventListener("change", this.handleMediaChange);
    this.media = null;

    const mode = this.el.getAttribute("data-collapse-mode") ?? "overlay";
    const collapse = this.el.getAttribute("data-collapse") ?? "lg";

    if (mode !== this.lastMode || collapse !== this.lastCollapse) {
      this.manualOverride = null;
      this.lastMode = mode;
      this.lastCollapse = collapse;
    }

    if (mode !== "mini" || collapse === "never") {
      this.responsiveMini = false;
      return;
    }

    if (collapse === "always") {
      this.responsiveMini = true;
      return;
    }

    const width = BREAKPOINTS[collapse];
    if (!width || typeof window.matchMedia !== "function") {
      this.responsiveMini = false;
      return;
    }

    this.media = window.matchMedia(`(max-width: ${width})`);
    this.responsiveMini = this.media.matches;
    this.media.addEventListener("change", this.handleMediaChange);
  }

  private handleMediaChange = (event: MediaQueryListEvent): void => {
    this.responsiveMini = event.matches;
    this.applyCollapsed();
  };

  private setManualOverride(override: boolean, context: CommandContext): CommandResult {
    const previous = this.effectiveCollapsed();
    this.manualOverride = override;
    const collapsed = this.effectiveCollapsed();
    if (collapsed === previous) return { ok: true, result: { collapsed } };
    this.applyCollapsed();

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
