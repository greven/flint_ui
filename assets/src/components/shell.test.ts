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
  collapse?: string;
  collapseMode?: string;
  miniToggle?: boolean;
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
    collapse,
    collapseMode,
    miniToggle = false,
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
      ${collapse ? `data-collapse="${collapse}"` : ""}
      ${collapseMode ? `data-collapse-mode="${collapseMode}"` : ""}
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
      ${
        miniToggle
          ? `<button data-shell-mini-toggle data-icon-collapsed="fl-icon-panel-open" data-icon-expanded="fl-icon-panel-close">
               <span data-shell-mini-icon class="fl-icon-panel-close"></span>
             </button>`
          : ""
      }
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

  // LiveView treats attributes written through hook.js() as sticky: the last
  // write is re-applied to the incoming tree on every patch, so it wins over
  // the server HTML. The mock records those ops so simulatePatch can emulate
  // the real patch semantics.
  const stickyOps = new Map<string, string | null>();
  const js = {
    setAttribute: vi.fn((node: HTMLElement, name: string, value: string) => {
      node.setAttribute(name, value);
      stickyOps.set(name, value);
    }),
    removeAttribute: vi.fn((node: HTMLElement, name: string) => {
      node.removeAttribute(name);
      stickyOps.set(name, null);
    }),
  };
  vi.spyOn(hook, "js").mockReturnValue(js as never);

  hook.mounted();

  const handle = el.querySelector<HTMLElement>("[data-part$='-resize-handle']");

  return { el, handle, hook, view, js, stickyOps };
}

/**
 * Emulates a LiveView patch of the shell root for the attribute under test:
 * morphdom reconciles the live element against the server HTML, except that
 * attributes written through hook.js() are sticky and keep their last
 * client-written value. Then the hook's updated() runs, as LiveView does.
 */
function simulatePatch(
  el: HTMLElement,
  hook: Shell,
  stickyOps: Map<string, string | null>,
  serverCollapsed: boolean,
): void {
  const sticky = stickyOps.get("data-sidebar-collapsed");
  const collapsed = sticky === undefined ? serverCollapsed : sticky !== null;
  if (collapsed) {
    el.setAttribute("data-sidebar-collapsed", "");
  } else {
    el.removeAttribute("data-sidebar-collapsed");
  }
  hook.updated();
}

afterEach(() => {
  document.body.innerHTML = "";
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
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

  it("marks the column animation so regions wipe instead of reflowing", () => {
    vi.useFakeTimers();
    try {
      const { el } = setup();
      expect(el.hasAttribute("data-sidebar-transitioning")).toBe(false);

      dispatchCommand(el, "shell", "toggle_sidebar");
      expect(el.hasAttribute("data-sidebar-transitioning")).toBe(true);

      // The mark clears when the grid transition ends.
      const ended = new Event("transitionend");
      Object.defineProperty(ended, "propertyName", { value: "grid-template-columns" });
      el.dispatchEvent(ended);
      expect(el.hasAttribute("data-sidebar-transitioning")).toBe(false);

      // Unrelated property transitions leave the mark alone.
      dispatchCommand(el, "shell", "toggle_sidebar");
      const other = new Event("transitionend");
      Object.defineProperty(other, "propertyName", { value: "opacity" });
      el.dispatchEvent(other);
      expect(el.hasAttribute("data-sidebar-transitioning")).toBe(true);

      // A timeout fallback clears it when no transitionend arrives.
      vi.advanceTimersByTime(600);
      expect(el.hasAttribute("data-sidebar-transitioning")).toBe(false);
    } finally {
      vi.useRealTimers();
    }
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

  it("lets the server override a client-toggled collapse", () => {
    const { el, hook, stickyOps } = setup({ onSidebarCollapse: "collapsed_changed" });

    // The header button collapses the rail client-side and notifies the server.
    dispatchCommand(el, "shell", "collapse_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    // The server echoes the toggle: the patch renders the attribute.
    simulatePatch(el, hook, stickyOps, true);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    // The playground switch turns the mini rail off: the server patch drops
    // the attribute, and the server wins over the earlier client toggle.
    simulatePatch(el, hook, stickyOps, false);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    // The hook adopted the server state: the next header toggle collapses again.
    dispatchCommand(el, "shell", "toggle_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("adopts a server collapse after a client-driven expand", () => {
    const { el, hook, stickyOps } = setup({ collapsed: true });

    dispatchCommand(el, "shell", "expand_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    // The server echoes the expand, then collapses the rail itself.
    simulatePatch(el, hook, stickyOps, false);
    simulatePatch(el, hook, stickyOps, true);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    dispatchCommand(el, "shell", "toggle_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);
  });

  it("keeps a client-driven collapse across echo patches", () => {
    const { el, hook, stickyOps } = setup();

    // Unbound: the server never renders the attribute.
    dispatchCommand(el, "shell", "collapse_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    // Unrelated patches echo the server HTML; morphdom wipes the client write
    // and the hook restores its own state.
    simulatePatch(el, hook, stickyOps, false);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
    simulatePatch(el, hook, stickyOps, false);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("carries the collapsed attribute below the breakpoint in mini mode", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el } = setup({ collapse: "lg", collapseMode: "mini" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("drops the collapsed attribute above the breakpoint in mini mode", () => {
    const media = {
      matches: false,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el } = setup({ collapse: "lg", collapseMode: "mini" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);
  });

  it("follows the breakpoint media in mini mode", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el } = setup({ collapse: "lg", collapseMode: "mini" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    const listener = media.addEventListener.mock.calls[0]?.[1] as (
      event: MediaQueryListEvent,
    ) => void;
    media.matches = false;
    listener({ matches: false } as MediaQueryListEvent);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    media.matches = true;
    listener({ matches: true } as MediaQueryListEvent);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("carries the collapsed attribute at every width with collapse always in mini mode", () => {
    const { el } = setup({ collapse: "always", collapseMode: "mini" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("ignores the breakpoint media outside mini mode", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el } = setup({ collapse: "lg", collapseMode: "overlay" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);
    expect(media.addEventListener).not.toHaveBeenCalled();
  });

  it("uses the correct breakpoint media queries", () => {
    const matchMedia = vi.fn(() => ({
      matches: false,
      media: "",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    }));
    vi.stubGlobal("matchMedia", matchMedia);

    // Each collapse breakpoint maps to its max-width media query. These values
    // mirror the registry's collapse_max block; this test catches drift.
    const expected: Record<string, string> = {
      sm: "(max-width: 39.999rem)",
      md: "(max-width: 47.999rem)",
      lg: "(max-width: 63.999rem)",
      xl: "(max-width: 79.999rem)",
      "2xl": "(max-width: 95.999rem)",
    };

    for (const [collapse, query] of Object.entries(expected)) {
      matchMedia.mockClear();
      setup({ collapse, collapseMode: "mini" });
      expect(matchMedia).toHaveBeenCalledWith(query);
    }
  });

  it("keeps the server baseline when mini mode ends", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el, hook, stickyOps } = setup({ collapse: "lg", collapseMode: "mini" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    // The server switches the mode back to overlay: the patch drops the mode
    // attribute and the responsive collapse goes with it.
    el.removeAttribute("data-collapse-mode");
    el.setAttribute("data-collapse-mode", "overlay");
    simulatePatch(el, hook, stickyOps, false);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);
  });

  it("lets a manual toggle override the responsive mini rail below the breakpoint", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el } = setup({ collapse: "lg", collapseMode: "mini" });
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);

    // The header button expands the rail even though the breakpoint is active.
    dispatchCommand(el, "shell", "expand_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    // And collapses it back to the mini rail.
    dispatchCommand(el, "shell", "toggle_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("resets a manual toggle override when the mode changes", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el, hook, stickyOps } = setup({ collapse: "lg", collapseMode: "mini" });

    // The user expanded the rail manually below the breakpoint.
    dispatchCommand(el, "shell", "expand_sidebar");
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    // The server switches the mode: the patch resets the override, so the
    // responsive mini rail applies again in the new mode's terms.
    el.setAttribute("data-collapse-mode", "overlay");
    simulatePatch(el, hook, stickyOps, false);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(false);

    // Back to mini: the responsive collapse returns, not the stale override.
    el.setAttribute("data-collapse-mode", "mini");
    simulatePatch(el, hook, stickyOps, false);
    expect(el.hasAttribute("data-sidebar-collapsed")).toBe(true);
  });

  it("swaps the mini toggle icon and aria-pressed with the visible state", () => {
    const media = {
      matches: true,
      media: "(max-width: 63.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };
    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el } = setup({ collapse: "lg", collapseMode: "mini", miniToggle: true });
    const button = el.querySelector<HTMLElement>("[data-shell-mini-toggle]");
    const icon = el.querySelector<HTMLElement>("[data-shell-mini-icon]");
    if (!button || !icon) throw new Error("mini toggle missing");

    // Mounted below the breakpoint: collapsed, so the expand glyph shows.
    expect(icon.classList.contains("fl-icon-panel-open")).toBe(true);
    expect(icon.classList.contains("fl-icon-panel-close")).toBe(false);
    expect(button.getAttribute("aria-pressed")).toBe("true");

    dispatchCommand(el, "shell", "expand_sidebar");
    expect(icon.classList.contains("fl-icon-panel-close")).toBe(true);
    expect(icon.classList.contains("fl-icon-panel-open")).toBe(false);
    expect(button.getAttribute("aria-pressed")).toBe("false");

    dispatchCommand(el, "shell", "collapse_sidebar");
    expect(icon.classList.contains("fl-icon-panel-open")).toBe(true);
    expect(button.getAttribute("aria-pressed")).toBe("true");
  });

  it("re-applies the mini toggle icon after a patch resets it", () => {
    const { el, hook, stickyOps } = setup({ collapsed: true, miniToggle: true });
    const button = el.querySelector<HTMLElement>("[data-shell-mini-toggle]");
    const icon = el.querySelector<HTMLElement>("[data-shell-mini-icon]");
    if (!button || !icon) throw new Error("mini toggle missing");

    expect(icon.classList.contains("fl-icon-panel-open")).toBe(true);

    // A patch re-renders the server HTML, resetting the icon class; the hook
    // restores the glyph that matches the visible state.
    icon.classList.remove("fl-icon-panel-open");
    icon.classList.add("fl-icon-panel-close");
    simulatePatch(el, hook, stickyOps, true);
    expect(icon.classList.contains("fl-icon-panel-open")).toBe(true);
    expect(icon.classList.contains("fl-icon-panel-close")).toBe(false);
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
