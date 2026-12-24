import { FlintHook, commandError, type CommandContext, type CommandResult } from "../lib/core";
import { TransientNodeRegistry } from "../lib/patch";

const TOAST = '[data-element="toast"]';
const CLOSE = '[data-part="close"]';
const ACTION = "[data-toast-action]";
const FALLBACK_HIDE_MS = 1_000;
const SETTLED_CLASS = "fl-toast-settled";
// Not `fl-toast-leave`: `phx-remove` re-adds that class, restarting the fade.
const EXIT_CLASS = "fl-toast-exit";
const SHIFT_DURATION_MS = 200;
const SHIFT_EASING = "cubic-bezier(0, 0, 0.2, 1)";
const REDUCED_MOTION = "(prefers-reduced-motion: reduce)";

function timeValue(value: string, fallback: number): number {
  const parsed = Number.parseFloat(value);
  if (!Number.isFinite(parsed)) return fallback;
  return value.trim().endsWith("s") && !value.trim().endsWith("ms") ? parsed * 1_000 : parsed;
}

interface Timer {
  duration: number;
  remaining: number;
  startedAt: number;
  handle: ReturnType<typeof setTimeout> | null;
}

interface Swipe {
  toast: HTMLElement;
  pointerId: number | undefined;
  startX: number;
  startY: number;
  dx: number;
  horizontal: boolean;
}

/** Owns the client half of a toast stack: timers, pause, cap, dismissal, top layer. */
export class Toaster extends FlintHook {
  static component = "toaster";
  static commandTargetsDescendants = true;

  protected commands() {
    return {
      show: (payload: Record<string, unknown>, _context: CommandContext) =>
        this.showCommand(payload),
      dismiss: (payload: Record<string, unknown>, context: CommandContext) =>
        this.dismissCommand(payload, context),
    };
  }

  private showCommand(payload: Record<string, unknown>): CommandResult {
    if (typeof payload.template !== "string" || payload.template === "") {
      return commandError("invalid_payload");
    }

    const template = Array.from(
      this.el.querySelectorAll<HTMLTemplateElement>("template[data-toast-template]"),
    ).find((candidate) => candidate.getAttribute("data-toast-template") === payload.template);
    if (!template) return commandError("not_found");

    this.showTemplate(template);
    return { ok: true };
  }

  private dismissCommand(payload: Record<string, unknown>, context: CommandContext): CommandResult {
    if (payload.id !== undefined && typeof payload.id !== "string") {
      return commandError("invalid_payload");
    }
    if (payload.reason !== undefined && typeof payload.reason !== "string") {
      return commandError("invalid_payload");
    }

    const toast = typeof payload.id === "string" ? this.findToast(payload.id) : this.newestToast();
    if (!toast) return commandError("not_found");

    this.dismiss(
      toast,
      typeof payload.reason === "string" ? payload.reason : "closed",
      context.notify,
    );
    return { ok: true };
  }

  private observer: MutationObserver | null = null;
  private timers = new Map<string, Timer>();
  private paused = false;
  private pointerInside = false;
  private focusInside = false;
  private syncing = false;
  private listeners: Array<[EventTarget, string, EventListener]> = [];
  private templateCounter = 0;
  private swipe: Swipe | null = null;
  private offsets = new Map<HTMLElement, number>();
  private shifts = new Map<HTMLElement, Animation>();
  private settled = new WeakSet<HTMLElement>();
  private settling = new WeakSet<HTMLElement>();
  // Dismissed ids; keeps a late patch from re-showing them before clear-flash.
  private dismissed = new Set<string>();
  private readonly clientToasts = new TransientNodeRegistry();

  mounted() {
    super.mounted();
    this.warnIfDuplicate();
    this.ensurePopover();
    this.bind();
    this.observe();
    this.sync();
  }

  updated() {
    super.updated();
    this.ensurePopover();
    this.resync();
  }

  destroyed() {
    super.destroyed();
    this.clientToasts.releaseAll();
    this.observer?.disconnect();
    this.observer = null;

    this.el.removeAttribute("data-stack-ready");
    this.el.removeAttribute("data-expanded");

    for (const timer of this.timers.values()) {
      if (timer.handle) clearTimeout(timer.handle);
    }
    this.timers.clear();

    for (const animation of this.shifts.values()) animation.cancel();
    this.shifts.clear();
    this.offsets.clear();

    for (const [target, type, listener] of this.listeners) {
      target.removeEventListener(type, listener);
    }
    this.listeners = [];
  }

  // --- Setup ---

  private warnIfDuplicate() {
    const toasters = document.querySelectorAll('[data-element="toaster"][phx-hook]');
    if (toasters.length > 1) {
      console.warn("[FlintUI] multiple toasters are mounted; render one FlintUI.toaster per page.");
    }
  }

  private bind() {
    this.listen("over", (event) => {
      const related = (event as PointerEvent).relatedTarget;
      if (!this.contains(related)) {
        this.pointerInside = true;
        this.updatePause();
        this.updateExpanded();
      }
    });

    this.listen("out", (event) => {
      const related = (event as PointerEvent).relatedTarget;
      if (!this.contains(related)) {
        this.pointerInside = false;
        this.updatePause();
        this.updateExpanded();
      }
    });

    this.listen("focusin", () => {
      this.focusInside = true;
      this.updatePause();
      this.updateExpanded();
    });

    this.listen("focusout", (event) => {
      if (!this.contains((event as FocusEvent).relatedTarget)) {
        this.focusInside = false;
        this.updatePause();
        this.updateExpanded();
      }
    });

    this.listen("keydown", (event) => this.handleKeydown(event as KeyboardEvent));
    this.listen("click", (event) => this.handleClick(event as MouseEvent));
    this.listen("pointerdown", (event) => this.handlePointerDown(event as PointerEvent));
    this.listen("pointermove", (event) => this.handlePointerMove(event as PointerEvent));
    this.listen("pointerup", (event) => this.finishSwipe(event as PointerEvent, false));
    this.listen("pointercancel", (event) => this.finishSwipe(event as PointerEvent, true));
    this.listen("animationstart", (event) => this.handleTimerBarStart(event as AnimationEvent));

    this.listenTo(document, "visibilitychange", () => this.updatePause());
    // Re-measure the deck; the flat list only needs a fresh FLIP baseline.
    this.listenTo(window, "resize", () => {
      if (this.isStacked() || this.el.hasAttribute("data-stack-ready")) {
        this.sync();
        return;
      }

      for (const animation of this.shifts.values()) animation.cancel();
      this.shifts.clear();
      this.offsets = this.measureOffsets();
    });
  }

  private listen(type: string, listener: EventListener) {
    // `pointerover`/`pointerout` bubble (unlike pointerenter/leave) and work with
    // pointer-events: none on the stack.
    const mapped = type === "over" ? "pointerover" : type === "out" ? "pointerout" : type;
    this.el.addEventListener(mapped, listener);
    this.listeners.push([this.el, mapped, listener]);
  }

  private listenTo(target: EventTarget, type: string, listener: EventListener) {
    target.addEventListener(type, listener);
    this.listeners.push([target, type, listener]);
  }

  private observe() {
    if (typeof MutationObserver === "undefined") return;

    this.observer = new MutationObserver(() => {
      if (!this.syncing) this.sync();
    });

    this.observer.observe(this.el, {
      childList: true,
      characterData: true,
      subtree: true,
      attributes: true,
      attributeFilter: ["data-duration", "data-state", "hidden"],
    });
  }

  private ensurePopover() {
    const el = this.el as HTMLElement & { showPopover?: () => void };
    if (typeof el.showPopover !== "function") return;

    if (el.getAttribute("popover") !== "manual") {
      el.setAttribute("popover", "manual");
    }

    let open = false;
    try {
      open = el.matches(":popover-open");
    } catch {
      open = el.dataset.popover === "open";
    }

    if (!open && !el.hidden) {
      try {
        el.showPopover();
      } catch {
        // No Popover API or detached element; the fixed-position fallback still shows it.
      }
    }
  }

  // --- Synchronization ---

  private sync() {
    if (this.syncing) return;
    this.syncing = true;

    // Cached offsets are the layout the user last saw; the DOM has already changed.
    const before = this.offsets;
    const toasts = this.toasts();
    const live = new Set<string>();

    this.settleEnterAnimations(toasts);

    for (const toast of toasts) {
      const id = this.idFor(toast);
      if (!id) continue;
      live.add(id);

      // A patch can restore the server's open state before clear-flash lands.
      if (this.dismissed.has(id)) {
        this.clearTimer(id);

        if (toast.getAttribute("data-state") !== "closing") {
          toast.setAttribute("data-state", "closing");
          toast.classList.add(EXIT_CLASS);
          toast.hidden = true;
        }

        continue;
      }

      if (toast.hidden || toast.getAttribute("data-state") === "closing") {
        this.clearTimer(id);
        continue;
      }

      const duration = this.durationFor(toast);
      if (duration <= 0) {
        this.clearTimer(id);
        continue;
      }

      const timer = this.timers.get(id);
      if (!timer || timer.duration !== duration) {
        this.resetTimer(id, duration);
      } else if (!this.paused && !timer.handle) {
        this.schedule(id, toast);
      }
    }

    for (const id of this.timers.keys()) {
      if (!live.has(id)) this.clearTimer(id);
    }

    // Drop ids once their element is gone so a reused id starts clean.
    for (const id of this.dismissed) {
      if (!live.has(id)) this.dismissed.delete(id);
    }

    this.enforceMax(toasts);
    this.syncTimerBars(toasts);

    if (this.isStacked()) {
      this.applyStackLayout();
    } else {
      this.clearStackLayout();
    }

    // morphdom drops this hook-owned attribute too; re-assert it.
    if (this.paused) {
      this.el.setAttribute("data-paused", "");
    } else {
      this.el.removeAttribute("data-paused");
    }

    this.syncing = false;
    this.ensurePopover();

    if (this.isStacked()) return;

    const after = this.measureOffsets();
    this.animateShifts(before, after);
    this.offsets = after;
  }

  private enforceMax(toasts: HTMLElement[]) {
    const max = Number.parseInt(this.el.getAttribute("data-max") ?? "", 10);
    if (!Number.isFinite(max) || max <= 0) return;

    const visible = toasts.filter(
      (toast) => !toast.hidden && toast.getAttribute("data-state") !== "closing",
    );

    let excess = visible.length - max;
    for (const toast of visible) {
      if (excess <= 0) break;
      this.dismiss(toast, "overflow");
      excess -= 1;
    }
  }

  // Moving a toast node replays the CSS enter animation; cancel the replay.
  private settleEnterAnimations(toasts: HTMLElement[]) {
    for (const toast of toasts) {
      if (typeof toast.getAnimations !== "function") {
        this.settled.add(toast);
        toast.classList.add(SETTLED_CLASS);
        continue;
      }

      const entering = toast
        .getAnimations()
        .filter((animation) => (animation as CSSAnimation).animationName === "fl-pop-in");

      if (this.settled.has(toast)) {
        // The class blocks the restart; cancel anything that started before it landed.
        toast.classList.add(SETTLED_CLASS);
        for (const animation of entering) animation.cancel();
        continue;
      }

      // A replayed animation can still be pending on the frame the patch lands.
      const active = entering.filter((animation) => {
        const state = animation.playState as string;
        return state === "running" || state === "pending";
      });

      if (active.length === 0) {
        this.settled.add(toast);
        toast.classList.add(SETTLED_CLASS);
        continue;
      }

      if (this.settling.has(toast)) continue;
      this.settling.add(toast);

      for (const animation of active) {
        animation.finished
          .then(() => {
            this.settled.add(toast);
            toast.classList.add(SETTLED_CLASS);
            this.settling.delete(toast);
          })
          .catch(() => {
            this.settling.delete(toast);
          });
      }
    }
  }

  // --- Stacked deck ---

  private isStacked(): boolean {
    return this.el.hasAttribute("data-stack");
  }

  /* morphdom drops hook-owned attributes and inline styles; restore them without animating. */
  private resync() {
    if (!this.isStacked() && !this.el.hasAttribute("data-stack-ready")) {
      this.sync();
      return;
    }

    this.el.setAttribute("data-stack-resync", "");
    this.sync();
    void this.el.offsetHeight;
    this.el.removeAttribute("data-stack-resync");
  }

  private updateExpanded() {
    const expanded = this.isStacked() && (this.pointerInside || this.focusInside || !!this.swipe);

    if (expanded) {
      this.el.setAttribute("data-expanded", "");
    } else {
      this.el.removeAttribute("data-expanded");
    }
  }

  /* Fanned offsets; DOM order is oldest first, so the newest toast is depth 0. */
  private applyStackLayout() {
    const toasts = this.toasts();
    const live = toasts.filter(
      (toast) => !toast.hidden && toast.getAttribute("data-state") !== "closing",
    );

    const count = live.length;
    const gap = Number.parseFloat(getComputedStyle(this.el).gap) || 0;

    // Read heights first to avoid a layout per toast.
    const heights = new Map<HTMLElement, number>();
    for (const toast of live) heights.set(toast, toast.offsetHeight || 0);

    let offset = 0;

    for (let depth = 0; depth < count; depth += 1) {
      const toast = live[count - 1 - depth];
      if (!toast) continue;

      const height = heights.get(toast) ?? 0;

      toast.setAttribute("data-stack-depth", String(depth));

      if (depth === 0) {
        toast.setAttribute("data-stack-front", "");
      } else {
        toast.removeAttribute("data-stack-front");
      }

      toast.style.setProperty("--_fl-toast-depth", String(depth));
      toast.style.setProperty("--_fl-toast-expanded-y", `${offset}px`);
      toast.style.zIndex = String(count - depth);

      offset += height + gap;
    }

    const total = count > 0 ? Math.max(0, offset - gap) : 0;

    if (count > 0) {
      this.el.style.setProperty("--_fl-toaster-expanded-height", `${total}px`);
    } else {
      this.el.style.removeProperty("--_fl-toaster-expanded-height");
    }

    // Set last so the deck appears composed, not mid-transition.
    this.el.setAttribute("data-stack-ready", "");
    this.updateExpanded();
  }

  private clearStackLayout() {
    if (!this.el.hasAttribute("data-stack-ready")) return;

    this.el.removeAttribute("data-stack-ready");
    this.el.removeAttribute("data-expanded");
    this.el.style.removeProperty("--_fl-toaster-expanded-height");

    for (const toast of this.toasts()) {
      toast.removeAttribute("data-stack-depth");
      toast.removeAttribute("data-stack-front");
      toast.style.removeProperty("--_fl-toast-depth");
      toast.style.removeProperty("--_fl-toast-expanded-y");
      toast.style.removeProperty("--_fl-toast-swipe-x");
      toast.style.removeProperty("z-index");
    }
  }

  // --- Layout shifts ---

  // FLIP over the slot jump when a toast enters or leaves the stack.
  private measureOffsets(): Map<HTMLElement, number> {
    const rootTop = this.el.getBoundingClientRect().top;
    const offsets = new Map<HTMLElement, number>();
    for (const toast of this.toasts()) {
      // A closing toast is pinned out of flow, so it no longer takes a slot.
      if (toast.hidden || toast.getAttribute("data-state") === "closing") continue;
      offsets.set(toast, rootTop + toast.offsetTop);
    }
    return offsets;
  }

  private animateShifts(before: Map<HTMLElement, number>, after: Map<HTMLElement, number>) {
    if (before.size === 0 || after.size === 0) return;
    if (this.reducedMotion()) return;

    const style = getComputedStyle(this.el);
    const duration = timeValue(style.getPropertyValue("--fl-duration-base"), SHIFT_DURATION_MS);
    const easing = style.getPropertyValue("--fl-ease-out").trim() || SHIFT_EASING;

    for (const [toast, next] of after) {
      const previous = before.get(toast);
      // A toast with no previous slot is entering; its own `fl-pop-in` runs.
      if (previous === undefined) continue;
      if (Math.abs(previous - next) < 0.5) continue;
      if (toast.hasAttribute("data-swiping")) continue;
      if (typeof toast.animate !== "function") continue;

      // Keep a running shift continuous from where it currently sits.
      const offset = previous + this.currentShift(toast) - next;
      if (Math.abs(offset) < 0.5) continue;

      this.shifts.get(toast)?.cancel();
      const animation = toast.animate(
        [{ transform: `translateY(${offset}px)` }, { transform: "translateY(0)" }],
        { duration, easing },
      );
      this.shifts.set(toast, animation);

      animation.finished
        .then(() => {
          if (this.shifts.get(toast) === animation) this.shifts.delete(toast);
        })
        .catch(() => {
          if (this.shifts.get(toast) === animation) this.shifts.delete(toast);
        });
    }
  }

  private currentShift(toast: HTMLElement): number {
    const transform = getComputedStyle(toast).transform;
    if (!transform || transform === "none") return 0;

    if (typeof DOMMatrixReadOnly === "function") {
      try {
        return new DOMMatrixReadOnly(transform).m42;
      } catch {
        return 0;
      }
    }

    const matched = transform.match(/matrix(?:3d)?\(([^)]+)\)/);
    if (!matched?.[1]) return 0;

    const values = matched[1].split(",");
    const y = (transform.startsWith("matrix3d") ? values[13] : values[5]) ?? "";
    return Number.parseFloat(y) || 0;
  }

  private reducedMotion(): boolean {
    return (
      typeof window !== "undefined" &&
      typeof window.matchMedia === "function" &&
      window.matchMedia(REDUCED_MOTION).matches
    );
  }

  // --- Timers ---

  private durationFor(toast: HTMLElement): number {
    const raw = toast.getAttribute("data-duration");
    if (!raw) return 0;

    const duration = Number.parseInt(raw, 10);
    return Number.isFinite(duration) && duration > 0 ? duration : 0;
  }

  private resetTimer(id: string, duration: number) {
    this.clearTimer(id);
    this.timers.set(id, { duration, remaining: duration, startedAt: 0, handle: null });

    const toast = this.toastFor(id);
    if (toast) {
      this.restartTimerBar(toast);
      if (!this.paused) this.schedule(id, toast);
    }
  }

  // Replacing the fill restarts the CSS band without touching timer bookkeeping.
  private restartTimerBar(toast: HTMLElement) {
    const fill = toast.querySelector<HTMLElement>('[data-part="timer-fill"]');
    if (!fill) return;
    fill.replaceWith(fill.cloneNode(true));
  }

  private schedule(id: string, toast: HTMLElement) {
    const timer = this.timers.get(id);
    if (!timer || timer.handle || this.paused) return;

    if (timer.remaining <= 0) {
      this.timers.delete(id);
      this.dismiss(toast, "timeout");
      return;
    }

    timer.startedAt = performance.now();
    timer.handle = setTimeout(() => {
      const current = this.timers.get(id);
      if (!current) return;
      this.timers.delete(id);
      current.handle = null;
      this.dismiss(toast, "timeout");
    }, timer.remaining);
  }

  private clearTimer(id: string) {
    const timer = this.timers.get(id);
    if (!timer) return;
    if (timer.handle) clearTimeout(timer.handle);
    this.timers.delete(id);
  }

  // A moved node replays the countdown band; seek it to the time already spent.
  private syncTimerBars(toasts: HTMLElement[]) {
    for (const toast of toasts) {
      const id = this.idFor(toast);
      if (!id) continue;

      const timer = this.timers.get(id);
      if (!timer) continue;

      const fill = toast.querySelector<HTMLElement>('[data-part="timer-fill"]');
      if (fill) this.seekTimerBar(fill, timer);
    }
  }

  // `sync` can run before the replacement animation exists; `animationstart` also seeks it.
  private handleTimerBarStart(event: AnimationEvent) {
    if (event.animationName !== "fl-toast-timer") return;

    const fill = event.target;
    if (!(fill instanceof HTMLElement)) return;

    const toast = this.toastFrom(fill);
    if (!toast) return;

    const id = this.idFor(toast);
    if (!id) return;

    const timer = this.timers.get(id);
    if (timer) this.seekTimerBar(fill, timer);
  }

  private seekTimerBar(fill: HTMLElement, timer: Timer) {
    if (typeof fill.getAnimations !== "function") return;

    const animation = fill
      .getAnimations()
      .find((candidate) => (candidate as CSSAnimation).animationName === "fl-toast-timer");
    if (!animation) return;

    // `remaining` excludes earlier segments; add only the current one so hover does not rewind.
    const elapsed =
      timer.duration - timer.remaining + (timer.handle ? performance.now() - timer.startedAt : 0);

    animation.currentTime = Math.max(0, Math.min(elapsed, timer.duration));
  }

  private updatePause() {
    const pauses = this.el.hasAttribute("data-pause-on-hover");
    const next = document.hidden || (pauses && (this.pointerInside || this.focusInside));
    if (next === this.paused) return;
    this.paused = next;

    if (next) {
      this.el.setAttribute("data-paused", "");
      for (const [id, timer] of this.timers) {
        if (!timer.handle) continue;
        clearTimeout(timer.handle);
        timer.handle = null;
        timer.remaining = Math.max(0, timer.remaining - (performance.now() - timer.startedAt));
        if (timer.remaining <= 0) {
          this.timers.delete(id);
          const toast = this.toastFor(id);
          if (toast) this.dismiss(toast, "timeout");
        }
      }
    } else {
      this.el.removeAttribute("data-paused");
      for (const [id, timer] of this.timers) {
        if (timer.handle) continue;
        const toast = this.toastFor(id);
        if (toast) this.schedule(id, toast);
      }
    }
  }

  // --- Dismissal ---

  private handleClick(event: MouseEvent) {
    const target = event.target;
    if (!(target instanceof Element)) return;

    const toast = this.toastFrom(target);
    if (!toast) return;

    if (target.closest(CLOSE)) {
      this.dismiss(toast, "closed");
      return;
    }

    const action = target.closest(ACTION);
    if (!action) return;

    if (action.getAttribute("data-toast-action") === "link") return;
    if (action.getAttribute("data-toast-dismiss") === "false") return;

    this.dismiss(toast, "action");
  }

  private handlePointerDown(event: PointerEvent) {
    if (event.button !== undefined && event.button !== 0) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const toast = this.toastFrom(target);
    if (!toast || !toast.hasAttribute("data-swipe")) return;

    if (
      target.closest(
        "button, a, input, textarea, select, option, [contenteditable], [data-no-swipe]",
      )
    ) {
      return;
    }

    this.swipe = {
      toast,
      pointerId: event.pointerId,
      startX: event.clientX,
      startY: event.clientY,
      dx: 0,
      horizontal: false,
    };

    try {
      toast.setPointerCapture(event.pointerId);
    } catch {
      // Pointer capture is progressive enhancement; root listeners still see moves.
    }
  }

  private handlePointerMove(event: PointerEvent) {
    const swipe = this.swipe;
    if (!swipe) return;
    if (this.isOtherPointer(event, swipe)) return;

    const dx = event.clientX - swipe.startX;
    const dy = event.clientY - swipe.startY;

    if (!swipe.horizontal) {
      if (Math.abs(dy) > 10 && Math.abs(dy) > Math.abs(dx)) {
        this.cancelSwipe();
        return;
      }

      if (Math.abs(dx) < 8 || Math.abs(dx) <= Math.abs(dy) * 1.2) return;

      swipe.horizontal = true;
      swipe.toast.setAttribute("data-swiping", "");
    }

    event.preventDefault();
    swipe.dx = dx;
    this.setSwipeOffset(swipe.toast, dx);
    swipe.toast.style.opacity = String(Math.max(0.35, 1 - Math.abs(dx) / 240));
  }

  // The deck takes the drag as a CSS variable; the flat list uses inline transform.
  private setSwipeOffset(toast: HTMLElement, dx: number) {
    if (this.isStacked()) {
      toast.style.setProperty("--_fl-toast-swipe-x", `${dx}px`);
    } else {
      toast.style.transform = `translateX(${dx}px)`;
    }
  }

  private clearSwipeOffset(toast: HTMLElement) {
    if (this.isStacked()) {
      toast.style.removeProperty("--_fl-toast-swipe-x");
    } else {
      toast.style.transform = "";
    }
  }

  private finishSwipe(event: PointerEvent, cancelled: boolean) {
    const swipe = this.swipe;
    if (!swipe || this.isOtherPointer(event, swipe)) return;

    this.swipe = null;
    const { toast, dx } = swipe;
    const width = toast.getBoundingClientRect().width || 320;
    const threshold = Math.max(60, width * 0.3);

    if (!cancelled && swipe.horizontal && Math.abs(dx) >= threshold) {
      toast.style.transition = "";
      this.clearSwipeOffset(toast);
      toast.style.opacity = "";
      toast.removeAttribute("data-swiping");
      this.updateExpanded();
      this.dismiss(toast, "swipe");
      return;
    }

    toast.style.transition = "transform 150ms ease-out, opacity 150ms ease-out";
    this.clearSwipeOffset(toast);
    toast.style.opacity = "";
    toast.removeAttribute("data-swiping");
    this.updateExpanded();
    setTimeout(() => {
      toast.style.transition = "";
    }, 160);
  }

  private cancelSwipe() {
    const swipe = this.swipe;
    this.swipe = null;
    if (!swipe) return;

    swipe.toast.style.transition = "";
    this.clearSwipeOffset(swipe.toast);
    swipe.toast.style.opacity = "";
    swipe.toast.removeAttribute("data-swiping");
    this.updateExpanded();
  }

  private isOtherPointer(event: PointerEvent, swipe: Swipe) {
    return (
      event.pointerId !== undefined &&
      swipe.pointerId !== undefined &&
      event.pointerId !== swipe.pointerId
    );
  }

  private handleKeydown(event: KeyboardEvent) {
    if (event.key !== "Escape") return;

    const focused =
      document.activeElement instanceof Element ? this.toastFrom(document.activeElement) : null;
    const toast = focused ?? this.newestToast();
    if (!toast || !toast.hasAttribute("data-dismissible")) return;

    event.preventDefault();
    event.stopPropagation();
    this.dismiss(toast, "escape");
  }

  private showTemplate(target: HTMLTemplateElement) {
    const name = target.getAttribute("data-toast-template");
    if (!name) return;

    const container = this.el.querySelector<HTMLElement>('[data-part="client-toasts"]');
    if (!container) return;

    const fragment = target.content.cloneNode(true) as DocumentFragment;
    const clones = Array.from(fragment.querySelectorAll<HTMLElement>(TOAST));
    if (clones.length === 0) return;

    for (const clone of clones) {
      this.templateCounter += 1;
      clone.id = `flint-toast-${name}-${this.templateCounter}`;
      // Client clones are not flash entries; keep only the optional dismissal callback.
      clone.removeAttribute("data-flash-key");
    }

    for (const clone of clones) {
      this.clientToasts.acquire(container, clone.id, clone, { append: true });
    }
    this.sync();
  }

  private dismiss(toast: HTMLElement, reason: string, notify = true) {
    if (toast.getAttribute("data-state") === "closing") return;

    const id = this.idFor(toast);
    // Hide-on-dismiss notices stay in the DOM and may be shown again.
    const hideInPlace = toast.hasAttribute("data-hide-on-dismiss");

    if (id) {
      this.clearTimer(id);
      if (!hideInPlace) this.dismissed.add(id);
    }

    toast.setAttribute("data-state", "closing");

    if (toast.hasAttribute("data-hide-on-dismiss")) {
      toast.hidden = true;
      toast.setAttribute("data-state", "closed");
      return;
    }

    // Pin out of flex flow so the keyed diff cannot shift survivors up a slot and back.
    const reduced = this.reducedMotion();

    if (reduced) {
      toast.hidden = true;
      toast.setAttribute("data-state", "closed");
    } else if (this.isStacked()) {
      // The deck is already out of flow, so the toast can fade in place.
      toast.classList.add(EXIT_CLASS);
    } else {
      this.floatClosing(toast);
      toast.classList.add(EXIT_CLASS);
    }

    const flashKey = toast.getAttribute("data-flash-key");
    const onDismiss = toast.getAttribute("data-on-dismiss");

    if (flashKey) {
      this.push("lv:clear-flash", { key: flashKey });
    }

    if (onDismiss && notify) {
      this.push(onDismiss, { ...this.dismissParams(toast), id: toast.id, reason });
    }

    if (!flashKey && !(onDismiss && notify)) {
      if (reduced) {
        this.removeToast(toast);
      } else {
        this.removeLocally(toast);
      }
      return;
    }

    // Hide it if the server reply is slow; the queued flash clear removes it on reconnect.
    setTimeout(() => {
      if (toast.isConnected) toast.hidden = true;
    }, FALLBACK_HIDE_MS);
  }

  private floatClosing(toast: HTMLElement) {
    const rect = toast.getBoundingClientRect();

    // Inside a sync the toast was already pushed up a slot; pin the position last seen.
    const top = this.syncing ? (this.offsets.get(toast) ?? rect.top) : rect.top;

    // Drop the pending shift; it would keep moving the pinned toast.
    this.shifts.get(toast)?.cancel();
    this.shifts.delete(toast);

    toast.style.position = "fixed";
    toast.style.top = `${top}px`;
    toast.style.left = `${rect.left}px`;
    toast.style.inlineSize = `${rect.width}px`;
    toast.style.zIndex = "1";
  }

  private removeToast(toast: HTMLElement): void {
    const container = this.el.querySelector<HTMLElement>('[data-part="client-toasts"]');
    const key = this.idFor(toast);

    if (container && key && this.clientToasts.release(container, key)) return;

    toast.remove();
  }

  private removeLocally(toast: HTMLElement) {
    const finish = () => {
      this.removeToast(toast);
    };

    toast.classList.add(EXIT_CLASS);

    if (typeof toast.getAnimations === "function" && toast.getAnimations().length > 0) {
      toast.addEventListener("animationend", finish, { once: true });
      setTimeout(finish, 400);
    } else {
      setTimeout(finish, 150);
    }
  }

  private dismissParams(toast: HTMLElement): Record<string, unknown> {
    const raw = toast.getAttribute("data-dismiss-params");
    if (!raw) return {};

    try {
      const parsed = JSON.parse(raw);
      return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {};
    } catch {
      return {};
    }
  }

  private push(event: string, payload: Record<string, unknown>) {
    try {
      this.pushEvent(event, payload);
    } catch {
      // A dead view drops the event; the local fallback still removes the toast.
    }
  }

  // --- Queries ---

  private toasts(): HTMLElement[] {
    return Array.from(this.el.querySelectorAll<HTMLElement>(TOAST)).filter(
      (toast) => toast.closest('[data-element="toaster"]') === this.el,
    );
  }

  private toastFor(id: string): HTMLElement | null {
    return this.toasts().find((toast) => this.idFor(toast) === id) ?? null;
  }

  private toastFrom(target: Element): HTMLElement | null {
    const toast = target.closest<HTMLElement>(TOAST);
    return toast && toast.closest('[data-element="toaster"]') === this.el ? toast : null;
  }

  private newestToast(): HTMLElement | null {
    const toasts = this.toasts().filter(
      (toast) => !toast.hidden && toast.getAttribute("data-state") !== "closing",
    );
    return toasts[toasts.length - 1] ?? null;
  }

  private idFor(toast: HTMLElement): string {
    return toast.id || toast.getAttribute("data-toast-id") || "";
  }

  private findToast(id: string): HTMLElement | null {
    return (
      this.toasts().find(
        (toast) =>
          toast.id === id ||
          toast.getAttribute("data-toast-id") === id ||
          toast.id === `flint-toast-${id}`,
      ) ?? null
    );
  }

  private contains(node: EventTarget | null): boolean {
    return node instanceof Node && this.el.contains(node);
  }
}
