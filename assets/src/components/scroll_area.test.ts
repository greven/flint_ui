import { afterEach, describe, expect, it, vi } from "vitest";
import { ScrollArea } from "./scroll_area";

interface SetupOptions {
  orientation?: "vertical" | "horizontal" | "both";
  visibility?: "hover" | "scroll" | "always" | "native";
  stick?: boolean;
  fine?: boolean;
  hideDelay?: number;
}

const flush = () => new Promise((resolve) => setTimeout(resolve, 20));

function define(el: HTMLElement, property: string, value: number) {
  Object.defineProperty(el, property, { configurable: true, value });
}

function setup(options: SetupOptions = {}) {
  const {
    orientation = "vertical",
    visibility = "hover",
    stick = false,
    fine = true,
    hideDelay = 800,
  } = options;

  document.body.innerHTML = `
    <div
      id="test"
      data-element="scroll_area"
      data-part="root"
      data-orientation="${orientation}"
      data-visibility="${visibility}"
      data-scroll-hide-delay="${hideDelay}"
      ${stick ? "data-stick-to-end" : ""}
    >
      <div data-part="viewport" tabindex="0">
        <div data-part="content">Content</div>
      </div>
      <div data-part="scrollbar" data-orientation="vertical">
        <div data-part="thumb" data-orientation="vertical"></div>
      </div>
      <div data-part="scrollbar" data-orientation="horizontal">
        <div data-part="thumb" data-orientation="horizontal"></div>
      </div>
      <div data-part="corner"></div>
    </div>
  `;

  const el = document.getElementById("test") as HTMLElement;
  const viewport = el.querySelector('[data-part="viewport"]') as HTMLElement;
  const verticalBar = el.querySelector(
    '[data-part="scrollbar"][data-orientation="vertical"]',
  ) as HTMLElement;
  const horizontalBar = el.querySelector(
    '[data-part="scrollbar"][data-orientation="horizontal"]',
  ) as HTMLElement;
  const verticalThumb = verticalBar.querySelector('[data-part="thumb"]') as HTMLElement;
  const horizontalThumb = horizontalBar.querySelector('[data-part="thumb"]') as HTMLElement;

  define(viewport, "clientHeight", 100);
  define(viewport, "clientWidth", 100);
  define(viewport, "scrollHeight", orientation === "horizontal" ? 100 : 400);
  define(viewport, "scrollWidth", orientation === "vertical" ? 100 : 400);
  define(verticalBar, "clientHeight", 100);
  define(verticalBar, "clientWidth", 100);
  define(horizontalBar, "clientHeight", 100);
  define(horizontalBar, "clientWidth", 100);
  define(verticalThumb, "offsetHeight", 24);
  define(horizontalThumb, "offsetWidth", 24);

  let resizeCallback: ResizeObserverCallback | null = null;

  class MockResizeObserver {
    observe = vi.fn();
    disconnect = vi.fn();

    constructor(callback: ResizeObserverCallback) {
      resizeCallback = callback;
    }
  }

  vi.stubGlobal("ResizeObserver", MockResizeObserver);
  vi.stubGlobal(
    "matchMedia",
    vi.fn((query: string) => ({
      matches: query.includes("pointer: fine") ? fine : false,
      media: query,
      onchange: null,
      addListener: vi.fn(),
      removeListener: vi.fn(),
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
      dispatchEvent: vi.fn(),
    })),
  );

  const view = {
    isDead: false,
    liveSocket: { transitions: { addAsyncTransition: vi.fn() } },
    pushHookEvent: vi.fn(() => Promise.resolve({ reply: null, ref: 0 })),
  };

  const hook = new ScrollArea(view as never, el);
  const js = {
    setAttribute: vi.fn((node: HTMLElement, name: string, value: string) =>
      node.setAttribute(name, value),
    ),
    removeAttribute: vi.fn((node: HTMLElement, name: string) => node.removeAttribute(name)),
  };
  vi.spyOn(hook, "js").mockReturnValue(js as never);

  hook.mounted();

  return {
    el,
    viewport,
    verticalBar,
    verticalThumb,
    horizontalThumb,
    hook,
    resize: () => resizeCallback?.([], {} as ResizeObserver),
  };
}

afterEach(() => {
  document.body.innerHTML = "";
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

describe("ScrollArea hook", () => {
  it("enhances on fine pointers and sizes the thumb from the ratio", () => {
    const { el, verticalThumb } = setup();

    expect(el.hasAttribute("data-enhanced")).toBe(true);
    expect(el.hasAttribute("data-overflow-y")).toBe(true);
    expect(verticalThumb.style.height).toBe("25px");
    expect(verticalThumb.style.transform).toBe("translateY(0px)");
  });

  it("keeps native scrollbars on coarse pointers or with visibility native", () => {
    const coarse = setup({ fine: false });
    expect(coarse.el.hasAttribute("data-enhanced")).toBe(false);

    const native = setup({ visibility: "native" });
    expect(native.el.hasAttribute("data-enhanced")).toBe(false);
  });

  it("shows hover bars while the pointer is inside", () => {
    const { el } = setup();

    el.dispatchEvent(new Event("pointerenter"));
    expect(el.hasAttribute("data-visible")).toBe(true);

    el.dispatchEvent(new Event("pointerleave"));
    expect(el.hasAttribute("data-visible")).toBe(false);
  });

  it("hides scroll-only bars after the delay", async () => {
    const { el, viewport } = setup({ visibility: "scroll", hideDelay: 10 });

    viewport.dispatchEvent(new Event("scroll"));
    expect(el.hasAttribute("data-visible")).toBe(true);

    await flush();
    expect(el.hasAttribute("data-visible")).toBe(false);
  });

  it("publishes overflow and edge flags", () => {
    const { el, viewport, hook } = setup();

    viewport.scrollTop = 100;
    hook.updated();
    expect(el.hasAttribute("data-overflow-y-start")).toBe(true);
    expect(el.hasAttribute("data-overflow-y-end")).toBe(true);

    viewport.scrollTop = 0;
    hook.updated();
    expect(el.hasAttribute("data-overflow-y-start")).toBe(false);
    expect(el.hasAttribute("data-overflow-y-end")).toBe(true);

    define(viewport, "scrollHeight", 100);
    hook.updated();
    expect(el.hasAttribute("data-overflow-y")).toBe(false);
  });

  it("follows content only while the user is at the end", async () => {
    const { el, viewport, hook, resize } = setup({ stick: true });

    expect(el.hasAttribute("data-stuck")).toBe(true);
    expect(viewport.scrollTop).toBe(400);

    viewport.scrollTop = 0;
    viewport.dispatchEvent(new Event("scroll"));
    await flush();
    expect(el.hasAttribute("data-stuck")).toBe(false);

    viewport.scrollTop = 300;
    viewport.dispatchEvent(new Event("scroll"));
    await flush();
    expect(el.hasAttribute("data-stuck")).toBe(true);

    define(viewport, "scrollHeight", 500);
    resize();
    expect(viewport.scrollTop).toBe(500);
    hook.updated();
  });

  it("responds to scroll-to commands", () => {
    const { el, viewport } = setup();

    el.dispatchEvent(new CustomEvent("fl:scroll-area:scroll-to", { detail: { target: "bottom" } }));
    expect(viewport.scrollTop).toBe(400);

    el.dispatchEvent(new CustomEvent("fl:scroll-area:scroll-to", { detail: { target: "top" } }));
    expect(viewport.scrollTop).toBe(0);

    el.dispatchEvent(new CustomEvent("fl:scroll-area:scroll-to", { detail: { x: 12, y: 34 } }));
    expect(viewport.scrollLeft).toBe(12);
    expect(viewport.scrollTop).toBe(34);
  });

  it("sizes the horizontal thumb", () => {
    const { viewport, horizontalThumb, hook } = setup({ orientation: "horizontal" });

    viewport.scrollLeft = 100;
    hook.updated();

    expect(horizontalThumb.style.width).toBe("25px");
    expect(horizontalThumb.style.transform).toBe("translateX(25px)");
  });

  it("moves the horizontal thumb toward the inline start in RTL", () => {
    const { el, viewport, horizontalThumb, hook } = setup({ orientation: "horizontal" });

    el.style.direction = "rtl";
    viewport.scrollLeft = -100;
    hook.updated();

    expect(horizontalThumb.style.transform).toBe("translateX(-25px)");
  });
});
