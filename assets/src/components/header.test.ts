import { afterEach, describe, expect, it, vi } from "vitest";
import { Header } from "./header";

interface SetupOptions {
  state?: "open" | "closed";
  mobile?: boolean;
  toggleLast?: boolean;
  measure?: boolean;
  shell?: boolean;
}

function setup(options: SetupOptions = {}) {
  const {
    state = "closed",
    mobile = false,
    toggleLast = false,
    measure = false,
    shell = false,
  } = options;

  const brand = `<div data-part="brand">Acme</div>`;
  const toggleButton = `
        <button
          id="toggle"
          data-part="toggle"
          aria-expanded="${state === "open"}"
          aria-controls="${mobile ? "site-header-mobile" : "site-header-nav"}"
          aria-label="Menu"
        >
          <span data-toggle-icon="closed" ${state === "open" ? "hidden" : ""}></span>
          <span data-toggle-icon="open" ${state === "open" ? "" : "hidden"}></span>
        </button>`;
  const navMarkup = `
        <div id="site-header-nav" data-part="nav" data-state="${state}" tabindex="-1">
          <a id="nav-link" href="/docs">Docs</a>
        </div>`;
  const actions = `<div data-part="actions"></div>`;
  const mobileMarkup = mobile
    ? `
        <div id="site-header-mobile" data-part="mobile" data-state="${state}" tabindex="-1">
          <a id="mobile-link" href="/mobile">Mobile</a>
        </div>`
    : "";

  const children = toggleLast
    ? [brand, navMarkup, actions, mobileMarkup, toggleButton].join("")
    : [brand, toggleButton, navMarkup, actions, mobileMarkup].join("");

  const headerMarkup = `
    <header
      id="site-header"
      data-element="header"
      data-part="root"
      data-state="${state}"
      ${mobile ? "data-mobile" : ""}
      ${measure ? "data-measure" : ""}
    >
      <div data-part="bar">
        ${children}
      </div>
    </header>
  `;

  document.body.innerHTML = shell
    ? `<div data-element="shell">${headerMarkup}</div>`
    : headerMarkup;

  const el = document.getElementById("site-header") as HTMLElement;
  const view = { isDead: false, liveSocket: {} };
  const hook = new Header(view as never, el);

  const js = {
    setAttribute: vi.fn((node: HTMLElement, name: string, value: string) =>
      node.setAttribute(name, value),
    ),
    removeAttribute: vi.fn((node: HTMLElement, name: string) => node.removeAttribute(name)),
  };
  vi.spyOn(hook, "js").mockReturnValue(js as never);

  hook.mounted();

  const toggle = document.getElementById("toggle") as HTMLElement;
  const nav = document.getElementById("site-header-nav") as HTMLElement;
  const mobilePanel = mobile
    ? (document.getElementById("site-header-mobile") as HTMLElement)
    : null;

  return { el, toggle, nav, mobilePanel, hook, js };
}

afterEach(() => {
  document.body.innerHTML = "";
  document.documentElement.style.removeProperty("--fl-header-measured-height");
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

function stubResizeObserver() {
  let callback: ResizeObserverCallback | null = null;
  const instance = {
    observe: vi.fn(),
    unobserve: vi.fn(),
    disconnect: vi.fn(),
  };

  class MockResizeObserver {
    constructor(next: ResizeObserverCallback) {
      callback = next;
    }

    observe = instance.observe;
    unobserve = instance.unobserve;
    disconnect = instance.disconnect;
  }

  vi.stubGlobal("ResizeObserver", MockResizeObserver);

  return {
    trigger: () => callback?.([], {} as ResizeObserver),
    instance,
  };
}

describe("Header hook", () => {
  it("toggles the nav panel and reflects the state in ARIA", () => {
    const { el, toggle, nav } = setup();

    toggle.dispatchEvent(new MouseEvent("click", { bubbles: true }));

    expect(el.getAttribute("data-state")).toBe("open");
    expect(nav.getAttribute("data-state")).toBe("open");
    expect(toggle.getAttribute("aria-expanded")).toBe("true");

    toggle.dispatchEvent(new MouseEvent("click", { bubbles: true }));

    expect(el.getAttribute("data-state")).toBe("closed");
    expect(nav.getAttribute("data-state")).toBe("closed");
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
  });

  it("targets the custom mobile panel when one is present", () => {
    const { el, toggle, nav, mobilePanel } = setup({ mobile: true });

    toggle.dispatchEvent(new MouseEvent("click", { bubbles: true }));

    expect(el.getAttribute("data-state")).toBe("open");
    expect(mobilePanel?.getAttribute("data-state")).toBe("open");
    expect(nav.getAttribute("data-state")).toBe("closed");
    expect(toggle.getAttribute("aria-expanded")).toBe("true");
  });

  it("swaps the toggle icons with the panel state", () => {
    const { toggle } = setup();
    const closed = toggle.querySelector<HTMLElement>('[data-toggle-icon="closed"]');
    const open = toggle.querySelector<HTMLElement>('[data-toggle-icon="open"]');

    expect(closed?.hasAttribute("hidden")).toBe(false);
    expect(open?.hasAttribute("hidden")).toBe(true);

    toggle.dispatchEvent(new MouseEvent("click", { bubbles: true }));

    expect(closed?.hasAttribute("hidden")).toBe(true);
    expect(open?.hasAttribute("hidden")).toBe(false);
  });

  it("moves focus into the panel when it precedes the toggle", () => {
    const { toggle, nav } = setup({ toggleLast: true });
    const link = nav.querySelector("a");

    toggle.dispatchEvent(new MouseEvent("click", { bubbles: true }));

    expect(document.activeElement).toBe(link);
  });

  it("keeps focus on the toggle when the panel follows it", () => {
    const { toggle } = setup();

    toggle.focus();
    toggle.dispatchEvent(new MouseEvent("click", { bubbles: true }));

    expect(document.activeElement).toBe(toggle);
  });

  it("closes on Escape and returns focus to the toggle", () => {
    const { el, toggle } = setup({ state: "open" });

    toggle.focus();
    toggle.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }));

    expect(el.getAttribute("data-state")).toBe("closed");
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
    expect(document.activeElement).toBe(toggle);
  });

  it("closes on an outside pointerdown", () => {
    const { el } = setup({ state: "open" });

    document.body.dispatchEvent(new Event("pointerdown", { bubbles: true }));

    expect(el.getAttribute("data-state")).toBe("closed");
  });

  it("stays open on a pointerdown inside the header", () => {
    const { el, toggle } = setup({ state: "open" });

    toggle.dispatchEvent(new Event("pointerdown", { bubbles: true }));

    expect(el.getAttribute("data-state")).toBe("open");
  });

  it("closes after following a link inside the panel", () => {
    const { el } = setup({ state: "open" });
    const link = document.getElementById("nav-link") as HTMLElement;

    link.addEventListener("click", (event) => event.preventDefault(), { once: true });
    link.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));

    expect(el.getAttribute("data-state")).toBe("closed");
  });

  it("closes on live navigation", () => {
    const { el } = setup({ state: "open" });

    document.dispatchEvent(new Event("phx:page-loading-start"));

    expect(el.getAttribute("data-state")).toBe("closed");
  });

  it("closes when a resize leaves the mobile layout", () => {
    const { el, toggle } = setup({ state: "open" });

    toggle.style.display = "none";
    window.dispatchEvent(new Event("resize"));

    expect(el.getAttribute("data-state")).toBe("closed");
  });

  it("syncs the server state on update", () => {
    const { el, toggle, hook } = setup({ state: "open" });

    el.setAttribute("data-state", "closed");
    hook.updated();

    expect(el.getAttribute("data-state")).toBe("closed");
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
  });

  it("publishes the measured height on the nearest shell when opted in", () => {
    const resize = stubResizeObserver();
    const { el } = setup({ measure: true, shell: true });
    const shell = document.querySelector<HTMLElement>('[data-element="shell"]') as HTMLElement;

    vi.spyOn(el, "getBoundingClientRect").mockReturnValue({
      height: 64,
    } as DOMRect);
    resize.trigger();

    expect(shell.style.getPropertyValue("--fl-header-measured-height")).toBe("64px");
    expect(resize.instance.observe).toHaveBeenCalledWith(el);
  });

  it("falls back to the document root without a shell", () => {
    stubResizeObserver();
    const { el } = setup({ measure: true });

    vi.spyOn(el, "getBoundingClientRect").mockReturnValue({
      height: 48,
    } as DOMRect);
    window.dispatchEvent(new Event("resize"));

    expect(document.documentElement.style.getPropertyValue("--fl-header-measured-height")).toBe(
      "48px",
    );
  });

  it("does not measure unless opted in", () => {
    const resize = stubResizeObserver();
    const { el } = setup({ shell: true });

    vi.spyOn(el, "getBoundingClientRect").mockReturnValue({
      height: 64,
    } as DOMRect);
    resize.trigger();

    expect(document.documentElement.style.getPropertyValue("--fl-header-measured-height")).toBe("");
    expect(
      document
        .querySelector<HTMLElement>('[data-element="shell"]')
        ?.style.getPropertyValue("--fl-header-measured-height"),
    ).toBe("");
  });

  it("stops measuring and clears the variable when the opt-in is removed", () => {
    const resize = stubResizeObserver();
    const { el, hook } = setup({ measure: true, shell: true });
    const shell = document.querySelector<HTMLElement>('[data-element="shell"]') as HTMLElement;

    vi.spyOn(el, "getBoundingClientRect").mockReturnValue({
      height: 64,
    } as DOMRect);
    window.dispatchEvent(new Event("resize"));
    expect(shell.style.getPropertyValue("--fl-header-measured-height")).toBe("64px");

    el.removeAttribute("data-measure");
    hook.updated();

    expect(shell.style.getPropertyValue("--fl-header-measured-height")).toBe("");
    expect(resize.instance.disconnect).toHaveBeenCalled();
  });
});
