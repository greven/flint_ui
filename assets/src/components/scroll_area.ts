import { FlintHook, commandError, type CommandContext, type CommandResult } from "../lib/core";

type Orientation = "vertical" | "horizontal" | "both";
type Visibility = "hover" | "scroll" | "always" | "native";

interface DragState {
  pointerId: number;
  thumb: HTMLElement;
  axis: "x" | "y";
  start: number;
  scroll: number;
  range: number;
  max: number;
}

export class ScrollArea extends FlintHook {
  static component = "scroll_area";

  protected commands() {
    return {
      scroll_to: (payload: Record<string, unknown>, context: CommandContext) =>
        this.scrollToCommand(payload, context),
    };
  }

  private scrollToCommand(
    payload: Record<string, unknown>,
    _context: CommandContext,
  ): CommandResult {
    const target = payload.target;
    const x = payload.x;
    const y = payload.y;
    const behavior = payload.behavior;

    if (target !== undefined && typeof target !== "string") return commandError("invalid_payload");
    if (x !== undefined && typeof x !== "number") return commandError("invalid_payload");
    if (y !== undefined && typeof y !== "number") return commandError("invalid_payload");
    if (behavior !== undefined && typeof behavior !== "string")
      return commandError("invalid_payload");

    const viewport = this.viewport;
    if (!viewport) return commandError("unavailable");

    const scrollBehavior: ScrollBehavior =
      behavior === "auto" ||
      (typeof window.matchMedia === "function" &&
        window.matchMedia("(prefers-reduced-motion: reduce)").matches)
        ? "auto"
        : "smooth";

    let top = viewport.scrollTop;
    let left = viewport.scrollLeft;

    if (target === "top") top = 0;
    if (target === "bottom") top = viewport.scrollHeight;
    if (target === "left") left = this.rtl ? this.endLeft() : 0;
    if (target === "right") left = this.rtl ? 0 : this.endLeft();

    if (typeof x === "number") left = x;
    if (typeof y === "number") top = y;

    this.scrollViewport(viewport, { top, left, behavior: scrollBehavior });
    return { ok: true };
  }

  private viewport: HTMLElement | null = null;
  private content: HTMLElement | null = null;
  private bars: HTMLElement[] = [];
  private resizeObserver: ResizeObserver | null = null;
  private frame: number | null = null;
  private hideTimer: number | null = null;
  private pointerInside = false;
  private drag: DragState | null = null;

  private get orientation(): Orientation {
    const value = this.el.getAttribute("data-orientation");
    return value === "horizontal" || value === "both" ? value : "vertical";
  }

  private get visibility(): Visibility {
    const value = this.el.getAttribute("data-visibility");
    if (value === "scroll" || value === "always" || value === "native") return value;
    return "hover";
  }

  private get enhanced(): boolean {
    return this.el.hasAttribute("data-enhanced");
  }

  private get stickToEnd(): boolean {
    return this.el.hasAttribute("data-stick-to-end");
  }

  private get rtl(): boolean {
    return getComputedStyle(this.el).direction === "rtl";
  }

  private get hideDelay(): number {
    const value = Number.parseInt(this.el.getAttribute("data-scroll-hide-delay") ?? "", 10);
    return Number.isFinite(value) && value >= 0 ? value : 800;
  }

  private directChild(part: string): HTMLElement | null {
    for (const child of Array.from(this.el.children)) {
      if (child instanceof HTMLElement && child.getAttribute("data-part") === part) {
        return child;
      }
    }

    return null;
  }

  private directChildren(part: string): HTMLElement[] {
    const result: HTMLElement[] = [];

    for (const child of Array.from(this.el.children)) {
      if (child instanceof HTMLElement && child.getAttribute("data-part") === part) {
        result.push(child);
      }
    }

    return result;
  }

  private childOf(container: HTMLElement, part: string): HTMLElement | null {
    for (const child of Array.from(container.children)) {
      if (child instanceof HTMLElement && child.getAttribute("data-part") === part) {
        return child;
      }
    }

    return null;
  }

  private setRuntimeAttribute(element: HTMLElement, name: string, enabled: boolean): void {
    if (enabled) {
      this.js().setAttribute(element, name, "");
    } else {
      this.js().removeAttribute(element, name);
    }
  }

  private syncParts(): void {
    const viewport = this.directChild("viewport");

    if (this.viewport !== viewport) {
      this.viewport?.removeEventListener("scroll", this.handleScroll);
      viewport?.addEventListener("scroll", this.handleScroll, { passive: true });
      this.viewport = viewport;
    }

    this.content = viewport ? this.childOf(viewport, "content") : null;
    this.bars = this.directChildren("scrollbar");

    this.resizeObserver?.disconnect();

    if (this.resizeObserver) {
      if (viewport) this.resizeObserver.observe(viewport);
      if (this.content) this.resizeObserver.observe(this.content);
    }
  }

  private enhance(): void {
    const finePointer =
      typeof window.matchMedia === "function" &&
      window.matchMedia("(hover: hover) and (pointer: fine)").matches;

    this.setRuntimeAttribute(this.el, "data-enhanced", finePointer && this.visibility !== "native");
  }

  private schedule(): void {
    if (this.frame !== null) return;

    const request =
      typeof requestAnimationFrame === "function"
        ? requestAnimationFrame
        : (callback: FrameRequestCallback) => window.setTimeout(callback, 16);

    this.frame = request(() => {
      this.frame = null;
      this.sync();
    });
  }

  private sync(): void {
    this.syncOverflow();
    this.syncBars();
  }

  private syncOverflow(): void {
    const viewport = this.viewport;
    if (!viewport) return;

    const xMax = Math.max(0, viewport.scrollWidth - viewport.clientWidth);
    const yMax = Math.max(0, viewport.scrollHeight - viewport.clientHeight);
    const xOverflow = xMax > 1;
    const yOverflow = yMax > 1;
    const xDistance = Math.abs(viewport.scrollLeft);

    this.setRuntimeAttribute(this.el, "data-overflow-x", xOverflow);
    this.setRuntimeAttribute(this.el, "data-overflow-y", yOverflow);
    this.setRuntimeAttribute(this.el, "data-overflow-x-start", xOverflow && xDistance > 1);
    this.setRuntimeAttribute(this.el, "data-overflow-x-end", xOverflow && xMax - xDistance > 1);
    this.setRuntimeAttribute(this.el, "data-overflow-y-start", yOverflow && viewport.scrollTop > 1);
    this.setRuntimeAttribute(
      this.el,
      "data-overflow-y-end",
      yOverflow && yMax - viewport.scrollTop > 1,
    );
  }

  private syncBars(): void {
    const viewport = this.viewport;
    if (!viewport) return;

    for (const bar of this.bars) {
      const thumb = this.childOf(bar, "thumb");
      if (!thumb) continue;

      if (bar.getAttribute("data-orientation") === "horizontal") {
        const track = bar.clientWidth;
        const view = viewport.clientWidth;
        const total = viewport.scrollWidth;
        const size = this.thumbSize(track, view, total);
        const max = Math.max(0, total - view);
        const offset =
          max > 0 && track > size ? ((track - size) * Math.abs(viewport.scrollLeft)) / max : 0;

        thumb.style.width = `${size}px`;
        thumb.style.height = "";
        thumb.style.transform = `translateX(${this.rtl ? -offset : offset}px)`;
      } else {
        const track = bar.clientHeight;
        const view = viewport.clientHeight;
        const total = viewport.scrollHeight;
        const size = this.thumbSize(track, view, total);
        const max = Math.max(0, total - view);
        const offset = max > 0 && track > size ? ((track - size) * viewport.scrollTop) / max : 0;

        thumb.style.height = `${size}px`;
        thumb.style.width = "";
        thumb.style.transform = `translateY(${offset}px)`;
      }
    }
  }

  private thumbSize(track: number, view: number, total: number): number {
    if (track <= 0 || total <= 0) return 0;
    return Math.min(track, Math.max(24, (track * view) / total));
  }

  private atEnd(): boolean {
    const viewport = this.viewport;
    if (!viewport) return true;

    if (this.orientation === "horizontal") {
      return Math.abs(viewport.scrollLeft) + viewport.clientWidth >= viewport.scrollWidth - 16;
    }

    return viewport.scrollHeight - viewport.scrollTop - viewport.clientHeight <= 16;
  }

  private endLeft(): number {
    const viewport = this.viewport;
    if (!viewport) return 0;

    const max = Math.max(0, viewport.scrollWidth - viewport.clientWidth);
    return this.rtl ? -max : max;
  }

  private scrollViewport(viewport: HTMLElement, options: ScrollToOptions): void {
    if (typeof viewport.scrollTo === "function") {
      viewport.scrollTo(options);
    } else {
      if (typeof options.top === "number") viewport.scrollTop = options.top;
      if (typeof options.left === "number") viewport.scrollLeft = options.left;
    }
  }

  private scrollToEnd(behavior: ScrollBehavior = "auto"): void {
    const viewport = this.viewport;
    if (!viewport) return;

    const left = this.orientation === "horizontal" ? this.endLeft() : viewport.scrollLeft;
    const top = this.orientation === "horizontal" ? viewport.scrollTop : viewport.scrollHeight;

    this.scrollViewport(viewport, { top, left, behavior });
  }

  private setVisible(visible: boolean): void {
    if (!this.enhanced) {
      this.js().removeAttribute(this.el, "data-visible");
      return;
    }

    this.setRuntimeAttribute(this.el, "data-visible", visible);
  }

  private show(): void {
    if (!this.enhanced || this.visibility === "native" || this.visibility === "always") return;
    this.setVisible(true);
  }

  private hideLater(): void {
    if (this.visibility === "always" || this.visibility === "native") return;

    if (this.hideTimer !== null) window.clearTimeout(this.hideTimer);

    this.hideTimer = window.setTimeout(() => {
      this.hideTimer = null;
      if (this.visibility === "hover" && this.pointerInside) return;
      this.setVisible(false);
    }, this.hideDelay);
  }

  private handlePointerEnter = (): void => {
    this.pointerInside = true;
    if (this.visibility === "hover") {
      this.show();
      if (this.hideTimer !== null) {
        window.clearTimeout(this.hideTimer);
        this.hideTimer = null;
      }
    }
  };

  private handlePointerLeave = (): void => {
    this.pointerInside = false;

    if (this.visibility === "hover") {
      if (this.hideTimer !== null) window.clearTimeout(this.hideTimer);
      this.hideTimer = null;
      this.setVisible(false);
    }
  };

  private handleScroll = (): void => {
    if (this.stickToEnd) {
      this.setRuntimeAttribute(this.el, "data-stuck", this.atEnd());
    }

    if (this.visibility === "hover" || this.visibility === "scroll") {
      this.show();
      this.hideLater();
    }

    this.schedule();
  };

  private handleResize = (): void => {
    if (this.stickToEnd && this.el.hasAttribute("data-stuck")) {
      this.scrollToEnd("auto");
    }

    this.schedule();
  };

  private handlePointerDown = (event: PointerEvent): void => {
    if (event.button !== 0) return;
    const target = event.target;
    if (!(target instanceof Element)) return;

    const bar = target.closest<HTMLElement>('[data-part="scrollbar"]');
    if (!bar || !this.bars.includes(bar)) return;

    const viewport = this.viewport;
    if (!viewport) return;

    event.preventDefault();

    const thumb = target.closest<HTMLElement>('[data-part="thumb"]');

    if (thumb && thumb.parentElement === bar) {
      const axis = bar.getAttribute("data-orientation") === "horizontal" ? "x" : "y";
      const track = axis === "x" ? bar.clientWidth : bar.clientHeight;
      const thumbSize = axis === "x" ? thumb.offsetWidth : thumb.offsetHeight;

      this.drag = {
        pointerId: event.pointerId,
        thumb,
        axis,
        start: axis === "x" ? event.clientX : event.clientY,
        scroll: axis === "x" ? viewport.scrollLeft : viewport.scrollTop,
        range: Math.max(1, track - thumbSize),
        max:
          axis === "x"
            ? Math.max(0, viewport.scrollWidth - viewport.clientWidth)
            : Math.max(0, viewport.scrollHeight - viewport.clientHeight),
      };

      thumb.setPointerCapture?.(event.pointerId);
      return;
    }

    const rect = bar.getBoundingClientRect();
    const horizontal = bar.getAttribute("data-orientation") === "horizontal";
    const ratio = horizontal
      ? (event.clientX - rect.left) / Math.max(1, rect.width)
      : (event.clientY - rect.top) / Math.max(1, rect.height);

    if (horizontal) {
      const max = Math.max(0, viewport.scrollWidth - viewport.clientWidth);
      const fraction = this.rtl ? 1 - ratio : ratio;
      this.scrollViewport(viewport, { left: (this.rtl ? -1 : 1) * fraction * max });
    } else {
      this.scrollViewport(viewport, {
        top: ratio * Math.max(0, viewport.scrollHeight - viewport.clientHeight),
      });
    }
  };

  private handlePointerMove = (event: PointerEvent): void => {
    const drag = this.drag;
    const viewport = this.viewport;
    if (!drag || !viewport || event.pointerId !== drag.pointerId) return;

    const current = drag.axis === "x" ? event.clientX : event.clientY;
    const delta = current - drag.start;
    const next = drag.scroll + (delta * drag.max) / drag.range;

    if (drag.axis === "x") {
      viewport.scrollLeft = next;
    } else {
      viewport.scrollTop = next;
    }
  };

  private handlePointerUp = (event: PointerEvent): void => {
    const drag = this.drag;
    if (!drag || event.pointerId !== drag.pointerId) return;

    drag.thumb.releasePointerCapture?.(event.pointerId);
    this.drag = null;
  };

  private handleWheel = (event: WheelEvent): void => {
    if (!this.enhanced) return;

    const target = event.target;
    if (!(target instanceof Element)) return;
    if (!target.closest('[data-part="scrollbar"]')) return;

    const viewport = this.viewport;
    if (!viewport) return;

    event.preventDefault();

    if (typeof viewport.scrollBy === "function") {
      viewport.scrollBy({ top: event.deltaY, left: event.deltaX });
    } else {
      viewport.scrollTop += event.deltaY;
      viewport.scrollLeft += event.deltaX;
    }
  };

  mounted(): void {
    super.mounted();

    if (typeof ResizeObserver !== "undefined") {
      this.resizeObserver = new ResizeObserver(() => this.handleResize());
    }

    this.el.addEventListener("pointerenter", this.handlePointerEnter);
    this.el.addEventListener("pointerleave", this.handlePointerLeave);
    this.el.addEventListener("pointerdown", this.handlePointerDown);
    this.el.addEventListener("pointermove", this.handlePointerMove);
    this.el.addEventListener("pointerup", this.handlePointerUp);
    this.el.addEventListener("pointercancel", this.handlePointerUp);
    this.el.addEventListener("wheel", this.handleWheel, { passive: false });

    this.syncParts();
    this.enhance();
    this.sync();

    if (this.stickToEnd) {
      this.scrollToEnd("auto");
      this.setRuntimeAttribute(this.el, "data-stuck", true);
    }
  }

  updated(): void {
    this.syncParts();
    this.enhance();

    if (this.stickToEnd && this.el.hasAttribute("data-stuck")) {
      this.scrollToEnd("auto");
    }

    this.sync();
  }

  destroyed(): void {
    super.destroyed();
    this.el.removeEventListener("pointerenter", this.handlePointerEnter);
    this.el.removeEventListener("pointerleave", this.handlePointerLeave);
    this.el.removeEventListener("pointerdown", this.handlePointerDown);
    this.el.removeEventListener("pointermove", this.handlePointerMove);
    this.el.removeEventListener("pointerup", this.handlePointerUp);
    this.el.removeEventListener("pointercancel", this.handlePointerUp);
    this.el.removeEventListener("wheel", this.handleWheel);

    this.viewport?.removeEventListener("scroll", this.handleScroll);
    this.resizeObserver?.disconnect();

    if (this.hideTimer !== null) window.clearTimeout(this.hideTimer);
    if (this.frame !== null) {
      if (typeof cancelAnimationFrame === "function") {
        cancelAnimationFrame(this.frame);
      } else {
        window.clearTimeout(this.frame);
      }
    }
  }
}
