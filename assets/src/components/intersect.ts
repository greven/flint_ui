import { FlintHook } from "../lib/core";

type NativeIntersectionObserver = InstanceType<typeof globalThis.IntersectionObserver>;

const EVENT = "fl:intersect:change";

/**
 * Observes the hook element itself and publishes its visibility.
 *
 * The component renders the element it observes (`as` is the tag), so there is
 * exactly one target and no child bookkeeping: LiveView can patch the subtree
 * freely and the observer keeps watching the same node. The hook writes
 * `data-enhanced` once observing, `data-intersecting` while the element
 * intersects, and `data-intersected` after the first intersection.
 *
 * When `data-intersect-event` is set, the state changes are pushed to the
 * server with the element id, the current state, and the intersection ratio.
 * The initial "not intersecting" callback is never pushed: it is the resting
 * state, not a change the user caused. With `data-once`, the observer disconnects
 * after the first intersection and `data-intersecting` stays at that state.
 */
export class Intersect extends FlintHook {
  private observer: NativeIntersectionObserver | null = null;
  private options = "";
  private rootElement: Element | null = null;
  private intersecting: boolean | null = null;
  private done = false;

  mounted(): void {
    super.mounted();
    this.observe();
  }

  updated(): void {
    this.sync();
  }

  destroyed(): void {
    this.done = true;
    this.observer?.disconnect();
    this.observer = null;

    this.el.removeAttribute("data-enhanced");
    this.el.removeAttribute("data-intersecting");
    this.el.removeAttribute("data-intersected");
  }

  private get disabled(): boolean {
    return this.el.hasAttribute("data-disabled");
  }

  private get once(): boolean {
    return this.el.hasAttribute("data-once");
  }

  private get eventName(): string | null {
    const name = this.el.getAttribute("data-intersect-event");
    return name && name.trim() !== "" ? name : null;
  }

  /**
   * Rebuilds the observer only when an input that affects it changed. This
   * keeps a patch from resetting a `once` that already fired, and keeps the
   * state attributes from being re-announced on every update.
   */
  private sync(): void {
    if (this.disabled) {
      this.teardown();
      return;
    }

    if (this.done) return;

    if (
      this.observer &&
      this.options === this.describe() &&
      this.rootElement === this.resolveRoot()
    ) {
      return;
    }

    this.teardown();
    this.observe();
  }

  private observe(): void {
    if (this.disabled || typeof globalThis.IntersectionObserver === "undefined") return;

    const options = this.readOptions();

    this.rootElement = options.root instanceof Element ? options.root : null;
    this.options = this.describe();

    this.observer = new globalThis.IntersectionObserver(
      (entries) => this.handleEntries(entries),
      options,
    );
    this.observer.observe(this.el);
    this.el.setAttribute("data-enhanced", "");
  }

  private teardown(): void {
    this.observer?.disconnect();
    this.observer = null;
  }

  private stop(): void {
    this.done = true;
    this.observer?.disconnect();
  }

  private describe(): string {
    return [
      this.el.getAttribute("data-threshold") ?? "",
      this.el.getAttribute("data-root-margin") ?? "",
      this.el.getAttribute("data-root") ?? "",
      this.once ? "1" : "0",
    ].join("|");
  }

  private readOptions(): IntersectionObserverInit {
    return {
      threshold: this.thresholds(),
      rootMargin: this.el.getAttribute("data-root-margin")?.trim() || "0px",
      root: this.resolveRoot(),
    };
  }

  /**
   * Accepts the space- or comma-separated browser syntax and drops values the
   * IntersectionObserver constructor would reject. The browser sorts and
   * de-duplicates thresholds itself, but doing it here keeps the error branch
   * out of the page.
   */
  private thresholds(): number[] {
    const raw = this.el.getAttribute("data-threshold") ?? "";
    const values = raw
      .split(/[\s,]+/)
      .map(Number)
      .filter((value) => Number.isFinite(value) && value >= 0 && value <= 1);

    const unique = [...new Set(values)].sort((a, b) => a - b);
    return unique.length > 0 ? unique : [0];
  }

  private resolveRoot(): Element | null {
    const id = this.el.getAttribute("data-root");
    if (!id) return null;

    const root = document.getElementById(id);
    return root && root !== this.el ? root : null;
  }

  private handleEntries(entries: IntersectionObserverEntry[]): void {
    for (const entry of entries) {
      if (entry.target === this.el) this.handleEntry(entry);
    }
  }

  private handleEntry(entry: IntersectionObserverEntry): void {
    const intersecting = entry.isIntersecting;
    const initial = this.intersecting === null;
    const changed = this.intersecting !== intersecting;

    this.intersecting = intersecting;

    if (intersecting) {
      this.el.setAttribute("data-intersecting", "");
      this.el.setAttribute("data-intersected", "");
    } else {
      this.el.removeAttribute("data-intersecting");
    }

    if (initial && !intersecting) return;
    if (!initial && !changed) {
      // `once` enabled after the element was already visible: no new state to
      // announce, but observation should still end.
      if (intersecting && this.once) this.stop();
      return;
    }

    this.emit(entry);

    if (intersecting && this.once) this.stop();
  }

  private emit(entry: IntersectionObserverEntry): void {
    const detail = {
      intersecting: entry.isIntersecting,
      ratio: entry.intersectionRatio,
    };

    this.el.dispatchEvent(new CustomEvent(EVENT, { bubbles: true, detail }));

    const event = this.eventName;
    if (!event) return;

    this.pushEvent(event, {
      id: this.el.id,
      intersecting: detail.intersecting,
      ratio: detail.ratio,
    });
  }
}
