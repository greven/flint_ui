import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { dispatchCommand } from "../lib/core";
import { Number as NumberHook } from "./number";

class MockIntersectionObserver {
  static instances: MockIntersectionObserver[] = [];

  readonly callback: IntersectionObserverCallback;
  readonly observed = new Set<Element>();

  constructor(callback: IntersectionObserverCallback) {
    this.callback = callback;
    MockIntersectionObserver.instances.push(this);
  }

  observe(el: Element): void {
    this.observed.add(el);
  }

  unobserve(el: Element): void {
    this.observed.delete(el);
  }

  disconnect(): void {
    this.observed.clear();
  }

  takeRecords(): IntersectionObserverEntry[] {
    return [];
  }

  trigger(isIntersecting: boolean): void {
    this.callback(
      [{ isIntersecting } as IntersectionObserverEntry],
      this as unknown as globalThis.IntersectionObserver,
    );
  }
}

interface SetupOptions {
  animate?: "ticker" | "roll";
  value?: string;
  text?: string;
  startValue?: string;
  duration?: string;
  delay?: string;
  locale?: string;
  reduced?: boolean;
}

let hook: NumberHook | null = null;
let frames: FrameRequestCallback[] = [];

function step(time: number): void {
  const queued = frames;
  frames = [];
  for (const frame of queued) frame(time);
}

function setup(options: SetupOptions = {}) {
  const {
    animate,
    value = "1234",
    text = "1,234",
    startValue = "0",
    duration = "1000",
    delay = "0",
    locale,
    reduced = false,
  } = options;

  document.body.innerHTML = `
    <span
      id="number"
      data-element="number"
      data-part="root"
      data-value="${value}"
      data-format="decimal"
      ${animate ? `data-animate="${animate}"` : ""}
      ${animate ? `data-start-value="${startValue}"` : ""}
      ${animate ? `data-duration="${duration}"` : ""}
      ${animate ? `data-delay="${delay}"` : ""}
      ${locale ? `data-locale="${locale}"` : ""}
    >
      <span data-part="value">${text}</span>
      <span data-part="visual" aria-hidden="true"></span>
    </span>
  `;

  vi.stubGlobal(
    "matchMedia",
    vi.fn(() => ({
      matches: reduced,
      media: "(prefers-reduced-motion: reduce)",
      onchange: null,
      addEventListener: () => undefined,
      removeEventListener: () => undefined,
      addListener: () => undefined,
      removeListener: () => undefined,
      dispatchEvent: () => false,
    })),
  );

  const el = document.getElementById("number") as HTMLElement;
  const view = { isDead: false, liveSocket: {} };
  const events: CustomEvent[] = [];

  el.addEventListener("fl:number:finish", (event) => {
    events.push(event as CustomEvent);
  });

  hook = new NumberHook(view as never, el);
  hook.mounted();

  return {
    el,
    events,
    value: el.querySelector<HTMLElement>('[data-part="value"]')!,
    visual: el.querySelector<HTMLElement>('[data-part="visual"]')!,
    observer: MockIntersectionObserver.instances.at(-1),
  };
}

beforeEach(() => {
  vi.useFakeTimers();
  vi.stubGlobal("IntersectionObserver", MockIntersectionObserver);
  vi.stubGlobal("requestAnimationFrame", (callback: FrameRequestCallback) => {
    frames.push(callback);
    return frames.length;
  });
  vi.stubGlobal("cancelAnimationFrame", () => undefined);
});

afterEach(() => {
  hook?.destroyed();
  hook = null;
  frames = [];
  MockIntersectionObserver.instances = [];
  vi.useRealTimers();
  vi.unstubAllGlobals();
  document.body.innerHTML = "";
});

describe("Number", () => {
  it("does nothing without an animate mode", () => {
    const { el, visual } = setup();

    expect(MockIntersectionObserver.instances).toHaveLength(0);
    expect(el.hasAttribute("data-animated")).toBe(false);
    expect(visual.children).toHaveLength(0);
  });

  it("ticker waits for the element to intersect", () => {
    const { el, visual, observer } = setup({ animate: "ticker" });

    expect(observer?.observed.has(el)).toBe(true);
    expect(el.hasAttribute("data-animated")).toBe(false);
    expect(visual.textContent).toBe("");

    observer?.trigger(true);

    expect(el.hasAttribute("data-animated")).toBe(true);
    expect(el.hasAttribute("data-animating")).toBe(true);
  });

  it("ticker counts to the value and restores the server text", () => {
    const { el, visual, observer, events } = setup({ animate: "ticker" });

    observer?.trigger(true);
    step(0);
    step(500);

    expect(visual.textContent).not.toBe("");
    expect(visual.textContent).not.toBe("1,234");

    step(1000);

    expect(visual.textContent).toBe("1,234");
    expect(el.hasAttribute("data-animating")).toBe(false);
    expect(events).toHaveLength(1);
    expect(events[0]?.detail).toEqual({ value: 1234 });
  });

  it("ticker starts immediately without IntersectionObserver", () => {
    vi.stubGlobal("IntersectionObserver", undefined);

    const { el, observer } = setup({ animate: "ticker" });

    expect(observer).toBeUndefined();
    expect(el.hasAttribute("data-animated")).toBe(true);
  });

  it("shows the final value at once when motion is reduced", () => {
    const { el, value, observer, events } = setup({ animate: "ticker", reduced: true });

    expect(observer).toBeUndefined();
    expect(value.textContent).toBe("1,234");
    expect(el.hasAttribute("data-animated")).toBe(false);
    expect(el.hasAttribute("data-animating")).toBe(false);
    expect(events).toHaveLength(1);
  });

  it("replays a ticker on the replay command", () => {
    const { el, observer, events } = setup({ animate: "ticker" });

    observer?.trigger(true);
    step(0);
    step(1000);
    expect(events).toHaveLength(1);

    dispatchCommand(el, "number", "replay");

    expect(el.hasAttribute("data-animating")).toBe(true);

    step(2000);
    step(3000);

    expect(events).toHaveLength(2);
    expect(el.hasAttribute("data-animating")).toBe(false);
  });

  it("roll leaves the first render static", () => {
    const { el, visual } = setup({ animate: "roll", text: "1,234" });

    expect(el.hasAttribute("data-animated")).toBe(false);
    expect(visual.children).toHaveLength(0);
  });

  it("roll animates only the digits that changed", () => {
    const { el, value, visual, events } = setup({ animate: "roll", text: "1,234" });

    value.textContent = "1,235";
    hook?.updated();

    expect(el.hasAttribute("data-animated")).toBe(true);
    expect(el.hasAttribute("data-animating")).toBe(true);
    expect(visual.querySelectorAll('[data-part="column"]')).toHaveLength(1);

    vi.advanceTimersByTime(1050);

    expect(visual.textContent).toBe("1,235");
    expect(el.hasAttribute("data-animating")).toBe(false);
    expect(events).toHaveLength(1);
    expect(events[0]?.detail).toEqual({ value: 1234 });
  });

  it("rolls a decreasing digit forward through the wrap", () => {
    const { value, visual } = setup({ animate: "roll", text: "1,235" });

    value.textContent = "1,230";
    hook?.updated();

    const strip = visual.querySelector<HTMLElement>('[data-part="strip"]')!;

    expect(strip.style.transform).toBe("translateY(-15em)");

    step(0);

    expect(strip.style.transform).toBe("translateY(-10em)");
  });

  it("roll keeps the formatting of the rendered strings", () => {
    const { value, visual } = setup({ animate: "roll", text: "1.234,50" });

    value.textContent = "1.234,51";
    hook?.updated();
    vi.advanceTimersByTime(1050);

    expect(visual.textContent).toBe("1.234,51");
  });
});
