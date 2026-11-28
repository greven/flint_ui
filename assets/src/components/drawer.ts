import { FlintHook } from "../lib/core";
import { focusFirst } from "../lib/focus";
import { lockScroll, unlockScroll } from "../lib/scroll-lock";
import {
  dispatchOverlayEvent,
  isTopOverlay,
  pushStateEvents,
  registerOverlay,
  rememberOpener,
  restoreOpener,
  scrollParent,
  unregisterOverlay,
  type OverlayState,
} from "../lib/overlay";

enum Events {
  Open = "fl:drawer:open",
  Close = "fl:drawer:close",
  Toggle = "fl:drawer:toggle",
  Change = "fl:drawer:change",
  Snap = "fl:drawer:snap",
}

type DrawerSide = "start" | "end" | "top" | "bottom";
type DrawerDrag = "none" | "dismiss" | "snap";

interface DragState {
  pointerId: number;
  side: DrawerSide;
  horizontal: boolean;
  startX: number;
  startY: number;
  extent: number;
  startHeight: number;
  started: boolean;
  offset: number;
  height: number;
  lastOffset: number;
  lastTime: number;
  velocity: number;
}

const BREAKPOINTS: Record<string, string> = {
  sm: "39.999rem",
  md: "47.999rem",
  lg: "63.999rem",
  xl: "79.999rem",
  "2xl": "95.999rem",
};

/**
 * Owns the client-side half of a drawer.
 *
 * The same element can be an in-flow rail or an overlay. Above the collapse
 * breakpoint it is part of the layout and none of the modal machinery runs;
 * below it, or when `collapse="always"`, opening calls `showModal()` so the
 * browser supplies the top-layer stack, inert background, focus containment,
 * and `Escape`. The hook adds scroll locking, server state, and pointer drag
 * for dismiss and snap gestures, plus toggles anywhere on the page.
 */
export class Drawer extends FlintHook {
  private state: OverlayState = "closed";
  private overlay = true;
  private modal = true;
  private closeOnEsc = true;
  private closeOnBackdrop = true;
  private lockScroll = true;
  private drag: DrawerDrag = "dismiss";
  private side: DrawerSide = "end";
  private snapPoints: number[] = [];
  private closeThreshold = 0.25;
  private offset = 0;

  private syncedOpened = false;
  private opener: HTMLElement | null = null;
  private locked = false;
  private scrollTarget: HTMLElement | null = null;

  private nativeMode: "none" | "modal" | "nonmodal" = "none";
  private nativeCloses = 0;

  private media: MediaQueryList | null = null;
  private toggleEls: HTMLElement[] = [];

  private pointerDownOnBackdrop = false;
  private dragState: DragState | null = null;
  private currentSnap: number | null = null;

  // --- Config and state ---

  private readConfig(): void {
    this.modal = this.el.hasAttribute("data-modal");
    this.closeOnEsc = this.el.hasAttribute("data-close-on-esc");
    this.closeOnBackdrop = this.el.hasAttribute("data-close-on-backdrop");
    this.lockScroll = this.el.hasAttribute("data-lock-scroll");
    this.side = (this.el.getAttribute("data-side") as DrawerSide) ?? "end";
    this.drag = (this.el.getAttribute("data-drag") as DrawerDrag) ?? "dismiss";
    this.closeThreshold = Number(this.el.getAttribute("data-close-threshold") ?? 0.25);
    this.offset = Number(this.el.getAttribute("data-offset") ?? 0) || 0;

    try {
      const parsed = JSON.parse(this.el.getAttribute("data-snap-points") ?? "[]");
      this.snapPoints = Array.isArray(parsed)
        ? parsed.filter(
            (point): point is number => typeof point === "number" && point > 0 && point <= 1,
          )
        : [];
    } catch {
      this.snapPoints = [];
    }
  }

  private serverOpened(): boolean {
    return this.el.getAttribute("data-opened") === "true";
  }

  private get panel(): HTMLElement | null {
    return this.parts.panel ?? null;
  }

  private get dialog(): HTMLDialogElement | null {
    return this.el instanceof HTMLDialogElement ? this.el : null;
  }

  private get backdrop(): HTMLElement | null {
    return this.parts.backdrop ?? null;
  }

  private get collapse(): string {
    return this.el.getAttribute("data-collapse") ?? "always";
  }

  private get activeModal(): boolean {
    return this.overlay && this.modal && this.state === "open";
  }

  private setState(state: OverlayState): void {
    this.state = state;
    this.js().setAttribute(this.el, "data-state", state);
  }

  private dispatch(event: Events, detail?: Record<string, unknown>): void {
    dispatchOverlayEvent(this.el, event, detail);
  }

  private pushState(state: OverlayState, emit: boolean): void {
    pushStateEvents(this.el, state, emit, (event, payload) => this.pushEvent(event, payload));
  }

  // --- Toggles ---

  private findToggles(): HTMLElement[] {
    return Array.from(document.querySelectorAll<HTMLElement>("[data-drawer-toggle]")).filter(
      (toggle) => {
        const value = toggle.getAttribute("data-drawer-toggle");
        return value === this.el.id || (value === "" && this.el.contains(toggle));
      },
    );
  }

  private bindToggles(): void {
    for (const toggle of this.toggleEls) {
      toggle.removeEventListener("click", this.handleToggle);
    }

    this.toggleEls = this.findToggles();

    for (const toggle of this.toggleEls) {
      toggle.addEventListener("click", this.handleToggle);
    }

    this.syncToggles();
  }

  private syncToggles(): void {
    const panel = this.panel;

    for (const toggle of this.toggleEls) {
      if (panel?.id) this.js().setAttribute(toggle, "aria-controls", panel.id);
      this.js().setAttribute(toggle, "aria-expanded", this.state === "open" ? "true" : "false");
    }
  }

  // --- Modal machinery ---

  private syncRootAria(): void {
    if (!this.overlay) {
      // In flow the dialog is a layout wrapper, not a dialog.
      this.js().setAttribute(this.el, "role", "none");
      this.js().removeAttribute(this.el, "aria-modal");
      return;
    }

    this.js().removeAttribute(this.el, "role");

    if (this.activeModal) {
      this.js().setAttribute(this.el, "aria-modal", "true");
    } else {
      this.js().removeAttribute(this.el, "aria-modal");
    }
  }

  private syncLock(): void {
    if (this.activeModal && this.lockScroll) {
      if (!this.locked) {
        this.scrollTarget = scrollParent(this.el);
        lockScroll(this.scrollTarget);
        this.locked = true;
      }
    } else {
      this.releaseLock();
    }
  }

  private releaseLock(): void {
    if (!this.locked) return;

    if (this.scrollTarget) unlockScroll(this.scrollTarget);
    this.scrollTarget = null;
    this.locked = false;
  }

  private syncStack(): void {
    if (this.overlay && this.state === "open") {
      registerOverlay(this.el, this.activeModal);
    } else {
      unregisterOverlay(this.el);
    }
  }

  /**
   * Keeps the native layer in step with the hook. Modal overlays use
   * `showModal()` so they share the top layer with modals; non-modal overlays
   * use `show()` and stay in the normal stacking context.
   */
  private syncLayer(): void {
    const dialog = this.dialog;
    if (!dialog) return;

    const desired: typeof this.nativeMode =
      !this.overlay || this.state !== "open" ? "none" : this.modal ? "modal" : "nonmodal";

    if (desired === this.nativeMode && (desired === "none" ? !dialog.open : dialog.open)) {
      return;
    }

    if (dialog.open) this.closeNative();

    if (desired === "none") {
      this.nativeMode = "none";
      return;
    }

    try {
      if (desired === "modal") {
        dialog.showModal();
      } else {
        dialog.show();
      }
      this.nativeMode = desired;
    } catch {
      // Older engines may not implement `show()` for a non-modal dialog.
      // The `open` attribute still gives the CSS a visible dialog.
      try {
        dialog.setAttribute("open", "");
        this.nativeMode = desired;
      } catch {
        this.nativeMode = "none";
      }
    }
  }

  /**
   * Closes the native dialog without letting the resulting `close` event look
   * like an external close. The event is consumed in `handleNativeClose`.
   */
  private closeNative(): void {
    const dialog = this.dialog;
    if (!dialog?.open) {
      this.nativeMode = "none";
      return;
    }

    this.nativeCloses += 1;

    try {
      dialog.close();
    } catch {
      this.nativeCloses -= 1;
    }

    this.nativeMode = "none";
  }

  private applyState(): void {
    this.js().setAttribute(this.el, "data-state", this.state);
    this.syncRootAria();
    this.syncLock();
    this.syncLayer();
    this.syncStack();
    this.syncToggles();
  }

  // --- Snap and drag ---

  /**
   * The viewport height available to the panel after the inset/offset gutter.
   * The gutter lives in `--fl-drawer-inset`; reading the custom property keeps
   * the math right because the resolved `inset-block-start`/`end` values also
   * include the panel's used position once it is anchored to an edge. The
   * offset fallback keeps the math correct without a stylesheet.
   */
  private availableHeight(): number {
    const panel = this.panel;
    const style = panel ? window.getComputedStyle(panel) : null;
    const inset = Number.parseFloat(style?.getPropertyValue("--fl-drawer-inset") ?? "") || 0;
    const gap = Math.max(inset, this.offset);

    return Math.max(window.innerHeight - gap * 2, 0);
  }

  private snapHeight(point: number): number {
    return Math.round(point * this.availableHeight());
  }

  private applySnapHeight(point: number): void {
    const panel = this.panel;
    if (!panel) return;

    panel.style.setProperty("--_fl-drawer-height", `${this.snapHeight(point)}px`);
  }

  /**
   * Maps a snapping sheet's height to a scrim opacity. The scrim is fully
   * opaque at the largest snap point and reaches zero at the height where a
   * release would dismiss the sheet.
   */
  private snapOpacity(height: number): number {
    const largest = this.snapPoints.length > 0 ? Math.max(...this.snapPoints) : 1;
    const available = this.availableHeight();
    const max = largest * available;
    const smallest = this.snapPoints.length > 0 ? Math.min(...this.snapPoints) : 0;
    const closeBelow = smallest * available * (1 - this.closeThreshold);
    const span = max - closeBelow;

    if (span <= 0) return height >= max ? 1 : 0;

    return Math.min(Math.max((height - closeBelow) / span, 0), 1);
  }

  private setBackdropOpacity(opacity: number): void {
    this.el.style.setProperty(
      "--_fl-drawer-backdrop-opacity",
      String(Math.min(Math.max(opacity, 0), 1)),
    );
  }

  private clearDragVars(): void {
    const panel = this.panel;
    if (!panel) return;

    panel.style.removeProperty("--_fl-drawer-x");
    panel.style.removeProperty("--_fl-drawer-y");
  }

  private nearestSnap(height: number): number | null {
    if (this.snapPoints.length === 0) return null;

    return this.snapPoints.reduce((nearest, point) =>
      Math.abs(this.snapHeight(point) - height) < Math.abs(this.snapHeight(nearest) - height)
        ? point
        : nearest,
    );
  }

  private emitSnap(point: number): void {
    if (this.currentSnap === point) return;

    this.currentSnap = point;
    this.dispatch(Events.Snap, { snapPoint: point });
  }

  private setDragging(dragging: boolean): void {
    if (dragging) {
      this.js().setAttribute(this.el, "data-dragging", "");
    } else {
      this.js().removeAttribute(this.el, "data-dragging");
    }
  }

  private handlePointerDown = (event: PointerEvent): void => {
    if (!this.overlay || this.state !== "open" || this.drag === "none") return;
    if (event.pointerType === "mouse" && event.button !== 0) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const interactive = target.closest(
      "a[href], button, input, select, textarea, [contenteditable]",
    );
    if (interactive) return;

    const vertical = this.side === "top" || this.side === "bottom";

    if (vertical && !target.closest('[data-part="handle"]')) {
      // With the handle hidden the header becomes the drag affordance.
      const headerDrag = !this.parts.handle && Boolean(target.closest('[data-part="header"]'));
      if (!headerDrag) return;
    }

    const panel = this.panel;
    if (!panel) return;

    const rect = panel.getBoundingClientRect();
    const horizontal = !vertical;

    this.dragState = {
      pointerId: event.pointerId,
      side: this.side,
      horizontal,
      startX: event.clientX,
      startY: event.clientY,
      extent: horizontal ? rect.width : rect.height,
      startHeight: rect.height,
      started: false,
      offset: 0,
      height: rect.height,
      lastOffset: 0,
      lastTime: event.timeStamp,
      velocity: 0,
    };

    window.addEventListener("pointermove", this.handlePointerMove, { passive: false });
    window.addEventListener("pointerup", this.handlePointerUp);
    window.addEventListener("pointercancel", this.handlePointerCancel);
  };

  private handlePointerMove = (event: PointerEvent): void => {
    const drag = this.dragState;
    if (!drag || event.pointerId !== drag.pointerId) return;

    const dx = event.clientX - drag.startX;
    const dy = event.clientY - drag.startY;
    const delta = drag.horizontal ? dx : dy;

    if (!drag.started) {
      if (Math.abs(delta) < 5) return;

      if (drag.horizontal && Math.abs(dx) < Math.abs(dy)) {
        this.endDrag();
        return;
      }

      drag.started = true;
      this.setDragging(true);
    }

    event.preventDefault();

    if (this.drag === "snap" && (drag.side === "top" || drag.side === "bottom")) {
      const raw = drag.side === "bottom" ? drag.startHeight - delta : drag.startHeight + delta;
      drag.height = Math.min(Math.max(raw, 0), this.availableHeight());
      this.panel?.style.setProperty("--_fl-drawer-height", `${drag.height}px`);
      this.setBackdropOpacity(this.snapOpacity(drag.height));
    } else {
      const raw =
        drag.side === "start"
          ? Math.min(Math.max(delta, -drag.extent), 0)
          : Math.max(Math.min(delta, drag.extent), 0);

      if (drag.side === "top" || drag.side === "bottom") {
        drag.offset =
          drag.side === "top"
            ? Math.min(Math.max(delta, -drag.extent), 0)
            : Math.max(Math.min(delta, drag.extent), 0);
        this.panel?.style.setProperty("--_fl-drawer-y", `${drag.offset}px`);
      } else {
        drag.offset = raw;
        this.panel?.style.setProperty("--_fl-drawer-x", `${drag.offset}px`);
      }

      const closeAt = drag.extent * this.closeThreshold;
      const progress = closeAt > 0 ? Math.min(Math.abs(drag.offset) / closeAt, 1) : 1;
      this.setBackdropOpacity(1 - progress);
    }

    const elapsed = Math.max(event.timeStamp - drag.lastTime, 1);
    const currentOffset = this.drag === "snap" ? drag.height : drag.offset;
    drag.velocity = Math.abs(currentOffset - drag.lastOffset) / elapsed;
    drag.lastOffset = currentOffset;
    drag.lastTime = event.timeStamp;
  };

  private handlePointerUp = (): void => {
    const drag = this.dragState;
    if (!drag) return;

    this.endDrag();

    if (!drag.started) return;

    if (this.drag === "snap" && (drag.side === "top" || drag.side === "bottom")) {
      const smallest = this.snapPoints.length > 0 ? Math.min(...this.snapPoints) : 0;
      const closeBelow = smallest * this.availableHeight() * (1 - this.closeThreshold);

      if (drag.height < closeBelow) {
        this.hide(true, true);
        return;
      }

      const point = this.nearestSnap(drag.height) ?? this.currentSnap;
      if (point !== null) {
        this.applySnapHeight(point);
        this.setBackdropOpacity(this.snapOpacity(this.snapHeight(point)));
        this.emitSnap(point);
      } else {
        this.setBackdropOpacity(1);
      }

      return;
    }

    const fast = drag.velocity > 0.6 && Math.abs(drag.offset) > 12;
    const far = Math.abs(drag.offset) > drag.extent * this.closeThreshold;

    if (fast || far) {
      this.hide(true, true);
    } else {
      this.clearDragVars();
      this.setBackdropOpacity(1);
    }
  };

  private handlePointerCancel = (): void => {
    const drag = this.dragState;

    this.endDrag();
    this.clearDragVars();

    if (drag?.started) {
      if (this.drag === "snap" && this.currentSnap !== null) {
        this.applySnapHeight(this.currentSnap);
        this.setBackdropOpacity(this.snapOpacity(this.snapHeight(this.currentSnap)));
      } else {
        this.setBackdropOpacity(1);
      }
    }
  };

  private endDrag(): void {
    window.removeEventListener("pointermove", this.handlePointerMove);
    window.removeEventListener("pointerup", this.handlePointerUp);
    window.removeEventListener("pointercancel", this.handlePointerCancel);
    this.dragState = null;
    this.setDragging(false);
  }

  // --- Opening and closing ---

  private show(emit = true, focus = true): void {
    if (!this.overlay) return;

    if (this.state === "open") {
      // A server re-render or a second command may find the state already
      // open while the native layer is behind. Reconcile it before focusing.
      this.applyState();
      if (focus) this.focusPanel();
      return;
    }

    this.opener = rememberOpener(this.el);
    this.setState("open");
    this.setBackdropOpacity(1);

    if (this.drag === "snap" && (this.side === "top" || this.side === "bottom")) {
      const initial = this.snapPoints.length > 0 ? Math.max(...this.snapPoints) : null;
      this.currentSnap = initial;

      if (initial !== null) this.applySnapHeight(initial);
    }

    this.applyState();

    if (focus) this.focusPanel();

    this.dispatch(Events.Change, { state: "open" });
    this.pushState("open", emit);
  }

  private hide(emit = true, returnFocus = true): void {
    if (this.state !== "open") {
      this.releaseLock();
      unregisterOverlay(this.el);
      this.syncLayer();
      return;
    }

    this.setState("closed");
    this.applyState();
    this.clearDragVars();
    this.endDrag();
    this.setBackdropOpacity(1);

    this.dispatch(Events.Change, { state: "closed" });
    this.pushState("closed", emit);

    if (returnFocus) restoreOpener(this.opener);
    this.opener = null;
  }

  private focusPanel(): void {
    const panel = this.panel;
    if (panel) focusFirst(panel, panel);
  }

  // --- Event handlers ---

  private handleToggle = (event: Event): void => {
    event.preventDefault();

    if (!this.overlay) return;

    if (this.state === "open") {
      this.hide(true, true);
    } else {
      this.show(true, true);
    }
  };

  private handleOpenCommand = (): void => {
    this.show(true, true);
  };

  private handleCloseCommand = (): void => {
    this.hide(true, true);
  };

  private handleToggleCommand = (): void => {
    if (this.state === "open") {
      this.hide(true, true);
    } else {
      this.show(true, true);
    }
  };

  private handlePointerDownRoot = (event: PointerEvent): void => {
    const backdrop = this.backdrop;
    const target = event.target;

    // The dialog root covers the full viewport. With an inset or offset the
    // gap between the panel and the edge is still root, not backdrop, so both
    // count as an outside click.
    this.pointerDownOnBackdrop = target === this.el || Boolean(backdrop && target === backdrop);
  };

  private handleClick = (event: MouseEvent): void => {
    const startedOnBackdrop = this.pointerDownOnBackdrop;
    this.pointerDownOnBackdrop = false;

    if (this.state !== "open") return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const backdrop = this.backdrop;
    const outside = target === this.el || Boolean(backdrop && target === backdrop);

    if (startedOnBackdrop && outside && this.closeOnBackdrop) {
      this.hide(true, true);
      return;
    }

    const panel = this.panel;
    if (!panel || !panel.contains(target)) return;

    if (target.closest('[data-part="close"]')) {
      this.hide(true, true);
      return;
    }

    const link = target.closest<HTMLAnchorElement>("a[href]");

    if (link) {
      this.hide(true, false);
    }
  };

  private handleKeydown = (event: KeyboardEvent): void => {
    if (this.state !== "open" || this.activeModal) return;
    if (!isTopOverlay(this.el)) return;

    if (event.key === "Escape" && this.closeOnEsc) {
      event.preventDefault();
      this.hide(true, true);
    }
  };

  private handleCancel = (event: Event): void => {
    // Native dialogs close on Escape through `cancel`. Take over the close so
    // the hook state, events, and exit path stay consistent.
    event.preventDefault();

    if (this.closeOnEsc) this.hide(true, true);
  };

  private handleNativeClose = (): void => {
    if (this.nativeCloses > 0) {
      this.nativeCloses -= 1;
      return;
    }

    if (this.state !== "open") {
      unregisterOverlay(this.el);
      return;
    }

    // Closed outside the hook, for example by a form with `method="dialog"`
    // or by application code calling `close()`.
    this.setState("closed");
    this.applyState();
    this.clearDragVars();
    this.endDrag();
    this.setBackdropOpacity(1);
    this.dispatch(Events.Change, { state: "closed" });
    this.pushState("closed", true);
    restoreOpener(this.opener);
    this.opener = null;
  };

  private handlePageLoading = (): void => {
    this.hide(true, false);
  };

  private handleMediaChange = (event: MediaQueryListEvent): void => {
    this.overlay = event.matches;

    if (!this.overlay && this.state === "open") this.hide(true, false);
  };

  private setupMedia(): void {
    this.media?.removeEventListener("change", this.handleMediaChange);
    this.media = null;

    const collapse = this.collapse;

    if (collapse === "always") {
      this.overlay = true;
      return;
    }

    if (collapse === "never") {
      this.overlay = false;
      return;
    }

    const width = BREAKPOINTS[collapse];
    if (!width || typeof window.matchMedia !== "function") return;

    this.media = window.matchMedia(`(max-width: ${width})`);
    this.overlay = this.media.matches;
    this.media.addEventListener("change", this.handleMediaChange);
  }

  // --- Lifecycle ---

  mounted(): void {
    super.mounted();

    this.readConfig();
    this.bindToggles();
    this.setupMedia();

    this.el.addEventListener(Events.Open, this.handleOpenCommand);
    this.el.addEventListener(Events.Close, this.handleCloseCommand);
    this.el.addEventListener(Events.Toggle, this.handleToggleCommand);
    this.el.addEventListener("cancel", this.handleCancel);
    this.el.addEventListener("close", this.handleNativeClose);
    this.el.addEventListener("pointerdown", this.handlePointerDownRoot);
    this.el.addEventListener("click", this.handleClick);
    this.panel?.addEventListener("pointerdown", this.handlePointerDown);

    document.addEventListener("keydown", this.handleKeydown);
    document.addEventListener("phx:page-loading-start", this.handlePageLoading);

    this.syncedOpened = this.serverOpened();

    if (this.syncedOpened && this.overlay) {
      this.show(false, true);
    } else {
      this.setState("closed");
      this.applyState();
    }
  }

  updated(): void {
    this.refreshParts();
    this.readConfig();

    this.panel?.removeEventListener("pointerdown", this.handlePointerDown);
    this.panel?.addEventListener("pointerdown", this.handlePointerDown);

    const wasOverlay = this.overlay;
    this.setupMedia();

    if (!this.overlay && this.state === "open") {
      this.hide(true, false);
    } else if (!wasOverlay && this.overlay && this.state !== "open" && this.syncedOpened) {
      this.show(false, true);
    }

    const nextOpened = this.serverOpened();
    const openedChanged = nextOpened !== this.syncedOpened;
    this.syncedOpened = nextOpened;

    if (openedChanged && this.overlay) {
      if (nextOpened) {
        this.show(false, true);
      } else {
        this.hide(false, false);
      }
    }

    this.bindToggles();
    this.applyState();
  }

  destroyed(): void {
    this.el.removeEventListener(Events.Open, this.handleOpenCommand);
    this.el.removeEventListener(Events.Close, this.handleCloseCommand);
    this.el.removeEventListener(Events.Toggle, this.handleToggleCommand);
    this.el.removeEventListener("cancel", this.handleCancel);
    this.el.removeEventListener("close", this.handleNativeClose);
    this.el.removeEventListener("pointerdown", this.handlePointerDownRoot);
    this.el.removeEventListener("click", this.handleClick);
    this.panel?.removeEventListener("pointerdown", this.handlePointerDown);

    document.removeEventListener("keydown", this.handleKeydown);
    document.removeEventListener("phx:page-loading-start", this.handlePageLoading);

    this.media?.removeEventListener("change", this.handleMediaChange);

    for (const toggle of this.toggleEls) {
      toggle.removeEventListener("click", this.handleToggle);
    }

    this.endDrag();
    this.clearDragVars();
    this.el.style.removeProperty("--_fl-drawer-backdrop-opacity");
    unregisterOverlay(this.el);
    this.releaseLock();
    this.closeNative();
    this.opener = null;
  }
}
