import { afterEach, describe, expect, it, vi } from "vitest";
import { dispatchCommand } from "../lib/core";
import { Shell } from "./shell";

interface SetupOptions {
  sidebarPosition?: "start" | "end";
  collapsed?: boolean;
  sidebarResizable?: boolean;
  asideResizable?: boolean;
  hasSidebar?: boolean;
  hasAside?: boolean;
  onSidebarResize?: string;
  onAsideResize?: string;
  onSidebarCollapse?: string;
}

function setup(options: SetupOptions = {}) {
  const {
    sidebarPosition = "start",
    collapsed = false,
    sidebarResizable = true,
    asideResizable = false,
    hasSidebar = true,
    hasAside = false,
    onSidebarResize,
    onAsideResize,
    onSidebarCollapse,
  } = options;

  document.body.innerHTML = `
    <div
      id="test"
      data-element="shell"
      data-sidebar-position="${sidebarPosition}"
      ${hasSidebar ? "data-sidebar" : ""}
      ${hasAside ? "data-aside" : ""}
      ${collapsed ? "data-sidebar-collapsed" : ""}
      ${onSidebarResize ? `data-on-sidebar-resize="${onSidebarResize}"` : ""}
      ${onAsideResize ? `data-on-aside-resize="${onAsideResize}"` : ""}
      ${onSidebarCollapse ? `data-on-sidebar-collapse="${onSidebarCollapse}"` : ""}
    >
      <div data-part="body">
        ${hasSidebar ? '<div data-part="sidebar"></div>' : ""}
        ${
          hasSidebar && sidebarResizable
            ? '<div data-part="sidebar-resize-handle" role="separator" tabindex="0"></div>'
            : ""
        }
        <div data-part="column"><div data-part="main"></div></div>
        ${hasAside ? '<div data-part="aside"></div>' : ""}
        ${
          hasAside && asideResizable
            ? '<div data-part="aside-resize-handle" role="separator" tabindex="0"></div>'
            : ""
        }
      </div>
    </div>
  `;

  const el = document.getElementById("test") as HTMLElement;

  // jsdom has no layout: rails measure 256px, or the dragged width once set;
  // limit probes resolve through their inline `var(...)` width.
  vi.spyOn(HTMLElement.prototype, "getBoundingClientRect").mockImplementation(function () {
    const self = this as HTMLElement;
    const inline = self.style.width;
    let width = 0;
    if (inline.includes("resize-min")) width = 192;
    else if (inline.includes("resize-max")) width = 384;
    else if (self.dataset.part === "sidebar" || self.dataset.part === "aside") {
      const rail = self.dataset.part as "sidebar" | "aside";
      const dragged = el.style.getPropertyValue(`--_fl-shell-${rail}-drag-size`);
      width = dragged ? Number.parseFloat(dragged) : 256;
    }
    return {
      width,
      height: 100,
      top: 0,
      left: 0,
      right: width,
      bottom: 100,
      x: 0,
      y: 0,
      toJSON: () => ({}),
    } as DOMRect;
  });

  const view = {
    isDead: false,
    liveSocket: { transitions: { addAsyncTransition: vi.fn() } },
    pushHookEvent: vi.fn(() => Promise.resolve({ reply: null, ref: 0 })),
  };

  const hook = new Shell(view as never, el);

  const js = {
    setAttribute: vi.fn((node: HTMLElement, name: string, value: string) =>
      node.setAttribute(name, value),
    ),
    removeAttribute: vi.fn((node: HTMLElement, name: string) => node.removeAttribute(name)),
  };
  vi.spyOn(hook, "js").mockReturnValue(js as never);

  hook.mounted();

  const handle = el.querySelector<HTMLElement>("[data-part$='-resize-handle']");

  return { el, handle, hook, view, js };
}

afterEach(() => {
  document.body.innerHTML = "";
  vi.restoreAllMocks();
});

describe("Shell hook mini rail", () => {
  it("toggles the collapsed attribute and emits the client event", () => {
    const { el } = setup();
    const events: boolean[] = [];
    el.addEventListener("fl:shell:sidebar-collapse", (event) => {
      events.push((event as CustomEvent).detail.collapsed);
    });

    dispatchCommand(el, "shell", "toggle_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    dispatchCommand(el, "shell", "toggle_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);
    expect(events).toEqual([true, false]);
  });

  it("supports explicit expand and collapse commands", () => {
    const { el } = setup({ collapsed: true });

    dispatchCommand(el, "shell", "expand_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    dispatchCommand(el, "shell", "collapse_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("pushes the server callback with the collapsed state", () => {
    const { el, view } = setup({ onSidebarCollapse: "collapsed_changed" });

    dispatchCommand(el, "shell", "collapse_sidebar");

    expect(view.pushHookEvent).toHaveBeenCalledWith(el, null, "collapsed_changed", {
      id: "test",
      collapsed: true,
    });
  });

  it("re-reads the server-rendered attribute on update", () => {
    const { el, hook } = setup();

    dispatchCommand(el, "shell", "collapse_sidebar");
    el.removeAttribute("data-sidebar-collapsed");
    hook.updated();

    dispatchCommand(el, "shell", "toggle_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });
});

describe("Shell hook keyboard resize", () => {
  it("moves the boundary inline and publishes the drag var", () => {
    const { el, handle } = setup();
    if (!handle) throw new Error("handle missing");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");

    // Sidebar at the start: ArrowLeft moves the boundary left, narrowing the rail.
    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowLeft", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("256px");
  });

  it("clamps at the resolved min and max vars", () => {
    const { el, handle } = setup();
    if (!handle) throw new Error("handle missing");

    for (let i = 0; i < 20; i++) {
      handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    }
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("384px");

    for (let i = 0; i < 40; i++) {
      handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowLeft", bubbles: true }));
    }
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("192px");
  });

  it("mirrors the arrow direction for an end-side rail", () => {
    const { el, handle } = setup({ sidebarPosition: "end" });
    if (!handle) throw new Error("handle missing");

    // Sidebar at the end: ArrowLeft moves the boundary left, widening the rail.
    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowLeft", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");
  });

  it("resets on Enter and via the reset command", () => {
    const { el, handle } = setup();
    if (!handle) throw new Error("handle missing");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    dispatchCommand(el, "shell", "reset_sidebar_size");
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("");
  });

  it("keeps the dragged width across unrelated patches", () => {
    const { el, handle, hook } = setup();
    if (!handle) throw new Error("handle missing");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");

    hook.updated();
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");
  });

  it("clears the dragged width when the server changes the declarative size", () => {
    const { el, handle, hook } = setup();
    if (!handle) throw new Error("handle missing");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");

    // A server patch that changes the preset hook clears the override.
    el.setAttribute("data-sidebar-size", "sm");
    hook.updated();
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("");

    // A custom length arrives as an inline declaration; changing it also clears.
    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("272px");
    el.setAttribute("style", "--fl-shell-sidebar-size: 20rem");
    hook.updated();
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("");
  });

  it("maintains aria value attributes from the measured width and limits", () => {
    const { handle } = setup();
    if (!handle) throw new Error("handle missing");

    expect(handle.getAttribute("aria-valuemin")).toBe("192");
    expect(handle.getAttribute("aria-valuemax")).toBe("384");
    expect(handle.getAttribute("aria-valuenow")).toBe("256");

    handle.dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));
    expect(handle.getAttribute("aria-valuenow")).toBe("272");
  });
});

describe("Shell hook pointer resize", () => {
  it("drags with pointer capture, clamps, and emits once on release", () => {
    const { el, handle, view } = setup({ onSidebarResize: "sidebar_resized" });
    if (!handle) throw new Error("handle missing");

    const events: Array<{ rail: string; size: number }> = [];
    el.addEventListener("fl:shell:resize", (event) => {
      events.push((event as CustomEvent).detail);
    });

    handle.dispatchEvent(
      new PointerEvent("pointerdown", { button: 0, pointerId: 1, clientX: 300, bubbles: true }),
    );
    expect(el.hasAttribute("data-dragging")).toBe(true);

    window.dispatchEvent(new PointerEvent("pointermove", { pointerId: 1, clientX: 340 }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("296px");

    // Beyond the max: clamps at 384.
    window.dispatchEvent(new PointerEvent("pointermove", { pointerId: 1, clientX: 900 }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("384px");

    window.dispatchEvent(new PointerEvent("pointerup", { pointerId: 1, clientX: 900 }));
    expect(el.hasAttribute("data-dragging")).toBe(false);
    expect(events).toEqual([{ rail: "sidebar", size: 384 }]);
    expect(view.pushHookEvent).toHaveBeenCalledWith(el, null, "sidebar_resized", {
      id: "test",
      size: 384,
    });
  });

  it("resets on double-click", () => {
    const { el, handle } = setup();
    if (!handle) throw new Error("handle missing");

    handle.dispatchEvent(
      new PointerEvent("pointerdown", { button: 0, pointerId: 1, clientX: 300, bubbles: true }),
    );
    window.dispatchEvent(new PointerEvent("pointermove", { pointerId: 1, clientX: 340 }));
    window.dispatchEvent(new PointerEvent("pointerup", { pointerId: 1, clientX: 340 }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("296px");

    handle.dispatchEvent(new MouseEvent("dblclick", { bubbles: true }));
    expect(el.style.getPropertyValue("--_fl-shell-sidebar-drag-size")).toBe("");
  });

  it("drags the aside on the opposite side of the sidebar", () => {
    const { el } = setup({ hasAside: true, asideResizable: true });
    const handle = el.querySelector<HTMLElement>("[data-part='aside-resize-handle']");
    if (!handle) throw new Error("handle missing");

    // Sidebar at the start puts the aside at the end: dragging left widens it.
    handle.dispatchEvent(
      new PointerEvent("pointerdown", { button: 0, pointerId: 1, clientX: 300, bubbles: true }),
    );
    window.dispatchEvent(new PointerEvent("pointermove", { pointerId: 1, clientX: 260 }));
    window.dispatchEvent(new PointerEvent("pointerup", { pointerId: 1, clientX: 260 }));

    expect(el.style.getPropertyValue("--_fl-shell-aside-drag-size")).toBe("296px");
  });
});
