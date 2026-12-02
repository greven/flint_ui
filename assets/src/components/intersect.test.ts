import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { Intersect } from "./intersect";

class MockIntersectionObserver {
  static instances: MockIntersectionObserver[] = [];

  readonly callback: IntersectionObserverCallback;
  readonly options?: IntersectionObserverInit;
  readonly observed = new Set<Element>();
  disconnected = false;

  constructor(callback: IntersectionObserverCallback, options?: IntersectionObserverInit) {
    this.callback = callback;
    this.options = options;
    MockIntersectionObserver.instances.push(this);
  }

  observe(el: Element): void {
    this.observed.add(el);
  }

  unobserve(el: Element): void {
    this.observed.delete(el);
  }

  disconnect(): void {
    this.disconnected = true;
    this.observed.clear();
  }

  takeRecords(): IntersectionObserverEntry[] {
    return [];
  }

  trigger(entry: Partial<IntersectionObserverEntry>): void {
    this.callback(
      [entry as IntersectionObserverEntry],
      this as unknown as globalThis.IntersectionObserver,
    );
  }
}

interface SetupOptions {
  threshold?: string;
  rootMargin?: string;
  root?: string;
  once?: boolean;
  event?: string;
  disabled?: boolean;
  withScroller?: boolean;
}

let hook: Intersect | null = null;

function setup(options: SetupOptions = {}) {
  const {
    threshold = "0",
    rootMargin = "0px",
    root,
    once = false,
    event,
    disabled = false,
    withScroller = false,
  } = options;

  document.body.innerHTML = `
    ${withScroller ? '<div id="scroller"></div>' : ""}
    <div
      id="target"
      data-element="intersect"
      data-part="root"
      data-threshold="${threshold}"
      data-root-margin="${rootMargin}"
      ${root ? `data-root="${root}"` : ""}
      ${once ? "data-once" : ""}
      ${event ? `data-intersect-event="${event}"` : ""}
      ${disabled ? "data-disabled" : ""}
    ></div>
  `;

  const el = document.getElementById("target") as HTMLElement;
  const view = { isDead: false, liveSocket: {} };

  hook = new Intersect(view as never, el);
  const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => ({}));

  hook.mounted();

  const observer = MockIntersectionObserver.instances.at(-1) as MockIntersectionObserver;

  return { el, hook, observer, pushEvent };
}

beforeEach(() => {
  vi.stubGlobal("IntersectionObserver", MockIntersectionObserver);
});

afterEach(() => {
  hook?.destroyed();
  hook = null;
  MockIntersectionObserver.instances = [];
  vi.unstubAllGlobals();
  document.body.innerHTML = "";
});

describe("Intersect", () => {
  it("observes its own element with the default options", () => {
    const { el, observer } = setup();

    expect(observer.observed.has(el)).toBe(true);
    expect(observer.options).toEqual({ threshold: [0], rootMargin: "0px", root: null });
    expect(el.hasAttribute("data-enhanced")).toBe(true);
  });

  it("parses and sanitises the threshold list", () => {
    const { observer } = setup({ threshold: "0 0.25 0.5 1 1 2 -1 nope" });

    expect(observer.options?.threshold).toEqual([0, 0.25, 0.5, 1]);
  });

  it("resolves the root element by id", () => {
    const { observer } = setup({ root: "scroller", withScroller: true });

    expect(observer.options?.root).toBe(document.getElementById("scroller"));
  });

  it("ignores a root that is the observed element", () => {
    const { observer } = setup({ root: "target" });

    expect(observer.options?.root).toBeNull();
  });

  it("does not announce the initial not-intersecting state", () => {
    const { el, observer, pushEvent } = setup({ event: "seen" });

    observer.trigger({ target: el, isIntersecting: false, intersectionRatio: 0 });

    expect(el.hasAttribute("data-intersecting")).toBe(false);
    expect(el.hasAttribute("data-intersected")).toBe(false);
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("announces the initial visible state and pushes the event", () => {
    const { el, observer, pushEvent } = setup({ event: "seen" });
    const listener = vi.fn();
    el.addEventListener("fl:intersect:change", listener);

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 0.75 });

    expect(el.hasAttribute("data-intersecting")).toBe(true);
    expect(el.hasAttribute("data-intersected")).toBe(true);
    expect(pushEvent).toHaveBeenCalledWith("seen", {
      id: "target",
      intersecting: true,
      ratio: 0.75,
    });

    expect(listener).toHaveBeenCalledTimes(1);
    expect(listener.mock.calls[0]?.[0].detail).toEqual({ intersecting: true, ratio: 0.75 });
  });

  it("keeps data-intersected and removes data-intersecting on leave", () => {
    const { el, observer, pushEvent } = setup({ event: "seen" });

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 1 });
    observer.trigger({ target: el, isIntersecting: false, intersectionRatio: 0 });

    expect(el.hasAttribute("data-intersecting")).toBe(false);
    expect(el.hasAttribute("data-intersected")).toBe(true);
    expect(pushEvent).toHaveBeenLastCalledWith("seen", {
      id: "target",
      intersecting: false,
      ratio: 0,
    });
  });

  it("publishes state without pushing when no event is set", () => {
    const { el, observer, pushEvent } = setup();

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 0.5 });

    expect(el.hasAttribute("data-intersecting")).toBe(true);
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("stops observing after the first intersection with once", () => {
    const { el, observer, pushEvent } = setup({ once: true, event: "seen" });

    observer.trigger({ target: el, isIntersecting: false, intersectionRatio: 0 });
    expect(observer.disconnected).toBe(false);

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 1 });

    expect(observer.disconnected).toBe(true);
    expect(el.hasAttribute("data-intersecting")).toBe(true);
    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("stops when once is enabled after an intersection", () => {
    const { el, observer, pushEvent } = setup({ event: "seen" });

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 1 });

    el.setAttribute("data-once", "");
    hook?.updated();

    const next = MockIntersectionObserver.instances[1] as MockIntersectionObserver;
    next.trigger({ target: el, isIntersecting: true, intersectionRatio: 1 });

    expect(next.disconnected).toBe(true);
    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("rebuilds the observer when an option changes", () => {
    const { el, observer } = setup();

    el.setAttribute("data-threshold", "0.5");
    hook?.updated();

    expect(observer.disconnected).toBe(true);
    expect(MockIntersectionObserver.instances).toHaveLength(2);
    expect(MockIntersectionObserver.instances[1]?.options?.threshold).toEqual([0.5]);
  });

  it("does not rebuild the observer when nothing changed", () => {
    const { hook: current } = setup();

    current.updated();

    expect(MockIntersectionObserver.instances).toHaveLength(1);
  });

  it("does not resume a completed once on update", () => {
    const { el, observer } = setup({ once: true });

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 1 });
    el.setAttribute("data-threshold", "0.5");
    hook?.updated();

    expect(MockIntersectionObserver.instances).toHaveLength(1);
  });

  it("stays inert when disabled and starts when enabled", () => {
    const { el } = setup({ disabled: true });

    expect(MockIntersectionObserver.instances).toHaveLength(0);
    expect(el.hasAttribute("data-enhanced")).toBe(false);

    el.removeAttribute("data-disabled");
    hook?.updated();

    expect(MockIntersectionObserver.instances).toHaveLength(1);
  });

  it("cleans up on destroy", () => {
    const { el, observer } = setup({ event: "seen" });

    observer.trigger({ target: el, isIntersecting: true, intersectionRatio: 1 });
    hook?.destroyed();

    expect(observer.disconnected).toBe(true);
    expect(el.hasAttribute("data-enhanced")).toBe(false);
    expect(el.hasAttribute("data-intersecting")).toBe(false);
    expect(el.hasAttribute("data-intersected")).toBe(false);
  });

  it("does nothing when IntersectionObserver is unavailable", () => {
    vi.stubGlobal("IntersectionObserver", undefined);

    const { el } = setup();

    expect(el.hasAttribute("data-enhanced")).toBe(false);
    expect(MockIntersectionObserver.instances).toHaveLength(0);
  });
});
