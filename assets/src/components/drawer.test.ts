import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { isTopOverlay } from "../lib/overlay";
import { resetScrollLock } from "../lib/scroll-lock";
import { dispatchCommand } from "../lib/core";
import { Drawer } from "./drawer";
import { Modal } from "./modal";

interface SetupOptions {
  opened?: boolean;
  modal?: boolean;
  closeOnEsc?: boolean;
  closeOnBackdrop?: boolean;
  lockScroll?: boolean;
  collapse?: string;
  side?: string;
  drag?: string;
  showHandle?: boolean;
  offset?: number;
  snapPoints?: number[];
  onOpen?: string;
  onClose?: string;
  onToggle?: string;
  focusable?: boolean;
}

const mounted: Drawer[] = [];
const openModals: Modal[] = [];

function setup(options: SetupOptions = {}) {
  const {
    opened = false,
    modal = true,
    closeOnEsc = true,
    closeOnBackdrop = true,
    lockScroll = true,
    collapse = "always",
    side = "end",
    drag = "dismiss",
    showHandle = true,
    offset = 0,
    snapPoints = [0.35, 0.7, 0.95],
    onOpen,
    onClose,
    onToggle,
    focusable = true,
  } = options;

  document.body.innerHTML = `
    <button id="opener">Open</button>
    <button id="toggle" data-drawer-toggle="drawer">Menu</button>
    <dialog
      id="drawer"
      data-element="drawer"
      data-part="root"
      data-opened="${opened}"
      data-state="closed"
      data-side="${side}"
      data-size="md"
      data-collapse="${collapse}"
      data-backdrop="dim"
      ${offset > 0 ? `data-offset="${offset}"` : ""}
      data-drag="${drag}"
      data-snap-points="${JSON.stringify(snapPoints)}"
      data-close-threshold="0.25"
      ${modal ? "data-modal" : ""}
      ${closeOnEsc ? "data-close-on-esc" : ""}
      ${closeOnBackdrop ? "data-close-on-backdrop" : ""}
      ${lockScroll ? "data-lock-scroll" : ""}
      ${onOpen ? `data-on-open="${onOpen}"` : ""}
      ${onClose ? `data-on-close="${onClose}"` : ""}
      ${onToggle ? `data-on-toggle="${onToggle}"` : ""}
    >
      <div data-part="backdrop" aria-hidden="true"></div>
      <div id="drawer-panel" data-part="panel" tabindex="-1">
        ${(side === "top" || side === "bottom") && showHandle ? '<div data-part="handle"></div>' : ""}
        <div data-part="header">
          <h2 data-part="title" id="drawer-title">Filters</h2>
        </div>
        <button data-part="close" aria-label="Close">x</button>
        <div data-part="body">
          ${
            focusable
              ? '<a id="inside-link" href="/docs">Docs</a><button id="inside">Inside</button>'
              : "No focusable content"
          }
        </div>
        <footer data-part="footer"><button id="footer-button">Apply</button></footer>
      </div>
    </dialog>
  `;

  const el = document.getElementById("drawer") as HTMLElement;
  const panel = document.getElementById("drawer-panel") as HTMLElement;
  const backdrop = el.querySelector<HTMLElement>('[data-part="backdrop"]') as HTMLElement;
  const close = el.querySelector<HTMLElement>('[data-part="close"]') as HTMLElement;
  const link = document.getElementById("inside-link") as HTMLElement | null;
  const toggle = document.getElementById("toggle") as HTMLElement;
  const opener = document.getElementById("opener") as HTMLElement;

  Object.defineProperty(panel, "getBoundingClientRect", {
    configurable: true,
    value: () => ({
      x: 0,
      y: 0,
      top: 0,
      left: 0,
      right: 320,
      bottom: 640,
      width: 320,
      height: 640,
      toJSON: () => ({}),
    }),
  });

  const view = { isDead: false, liveSocket: {} };
  const hook = new Drawer(view as never, el);

  const js = {
    setAttribute: vi.fn((node: HTMLElement, name: string, value: string) =>
      node.setAttribute(name, value),
    ),
    removeAttribute: vi.fn((node: HTMLElement, name: string) => node.removeAttribute(name)),
    ignoreAttributes: vi.fn(),
  };
  vi.spyOn(hook, "js").mockReturnValue(js as never);

  const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

  hook.mounted();
  mounted.push(hook);

  return {
    el,
    panel,
    backdrop,
    close,
    link,
    toggle,
    opener,
    hook,
    js,
    pushEvent,
  };
}

function pointer(
  type: string,
  target: EventTarget,
  x: number,
  y: number,
  pointerId = 1,
): MouseEvent {
  const event = new MouseEvent(type, {
    bubbles: true,
    cancelable: true,
    clientX: x,
    clientY: y,
  });
  Object.defineProperty(event, "pointerId", { value: pointerId });
  target.dispatchEvent(event);
  return event;
}

function click(element: HTMLElement) {
  element.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
}

beforeEach(() => {
  resetScrollLock();
});

afterEach(() => {
  mounted.splice(0).forEach((hook) => hook.destroyed());
  openModals.splice(0).forEach((modal) => modal.destroyed());
  document.body.innerHTML = "";
  resetScrollLock();
  vi.restoreAllMocks();
});

describe("Drawer hook", () => {
  it("wires a matching toggle and starts closed", () => {
    const { el, toggle } = setup();

    expect(el.dataset.state).toBe("closed");
    expect(toggle.getAttribute("aria-controls")).toBe("drawer-panel");
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
  });

  it("keeps the native open attribute hook-owned across server patches", () => {
    const { el, js } = setup();

    // morphdom must leave `open` alone, or syncLayer re-shows the dialog on
    // every patch and showModal's focusing steps steal focus mid-interaction.
    expect(js.ignoreAttributes).toHaveBeenCalledWith(el, ["open"]);
  });

  it("opens in the native top layer from a toggle and moves focus", () => {
    const { el, toggle, close } = setup();

    toggle.focus();
    click(toggle);

    expect(el.dataset.state).toBe("open");
    expect(el.hasAttribute("open")).toBe(true);
    expect(el.getAttribute("aria-modal")).toBe("true");
    expect(el.hasAttribute("role")).toBe(false);
    expect(toggle.getAttribute("aria-expanded")).toBe("true");
    expect(document.activeElement).toBe(close);
    expect(document.documentElement.style.overflow).toBe("hidden");
    expect(document.body.style.position).toBe("");
  });

  it("closes from the close button and restores focus", () => {
    const { el, toggle, close } = setup();

    toggle.focus();
    click(toggle);
    click(close);

    expect(el.dataset.state).toBe("closed");
    expect(el.hasAttribute("open")).toBe(false);
    expect(el.hasAttribute("aria-modal")).toBe(false);
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
    expect(document.activeElement).toBe(toggle);
    expect(document.documentElement.style.overflow).toBe("");
    expect(document.body.style.position).toBe("");
  });

  it("closes on the native cancel event and restores focus", () => {
    const { el, toggle, close } = setup();

    toggle.focus();
    click(toggle);
    expect(document.activeElement).toBe(close);

    el.dispatchEvent(new Event("cancel", { bubbles: true, cancelable: true }));

    expect(el.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(toggle);
  });

  it("ignores cancel when close_on_esc is off", () => {
    const { el, toggle } = setup({ closeOnEsc: false });

    click(toggle);
    const event = new Event("cancel", { bubbles: true, cancelable: true });
    el.dispatchEvent(event);

    expect(event.defaultPrevented).toBe(true);
    expect(el.dataset.state).toBe("open");
  });

  it("closes on a backdrop pointer sequence", () => {
    const { el, toggle, backdrop } = setup();

    toggle.focus();
    click(toggle);
    pointer("pointerdown", backdrop, 0, 0);
    click(backdrop);

    expect(el.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(toggle);
  });

  it("ignores a click that did not start on the backdrop", () => {
    const { el, toggle, backdrop, panel } = setup();

    click(toggle);
    pointer("pointerdown", panel, 10, 10);
    click(backdrop);

    expect(el.dataset.state).toBe("open");
  });

  it("closes after following a link inside the panel", () => {
    const { el, toggle, link } = setup();

    click(toggle);
    link?.addEventListener("click", (event) => event.preventDefault(), { once: true });
    if (link) click(link);

    expect(el.dataset.state).toBe("closed");
  });

  it("keeps a non-modal drawer open without modal semantics or scroll locking", () => {
    const { el, toggle } = setup({ modal: false });

    click(toggle);

    expect(el.dataset.state).toBe("open");
    expect(el.hasAttribute("open")).toBe(true);
    expect(el.hasAttribute("aria-modal")).toBe(false);
    expect(document.documentElement.style.overflow).toBe("");
  });

  it("does not lock scroll when lock_scroll is off", () => {
    const { toggle } = setup({ lockScroll: false });

    click(toggle);

    expect(document.documentElement.style.overflow).toBe("");
  });

  it("syncs the server state on update", () => {
    const { el, hook, toggle } = setup();

    el.setAttribute("data-opened", "true");
    hook.updated();

    expect(el.dataset.state).toBe("open");
    expect(toggle.getAttribute("aria-expanded")).toBe("true");

    el.setAttribute("data-opened", "false");
    hook.updated();

    expect(el.dataset.state).toBe("closed");
    expect(toggle.getAttribute("aria-expanded")).toBe("false");
    expect(document.documentElement.style.overflow).toBe("");
  });

  it("does not push server events for the initial opened state", () => {
    const { pushEvent } = setup({ opened: true, onOpen: "drawer_opened" });

    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("pushes the configured open, close, and toggle events", () => {
    const { hook, pushEvent, toggle, close } = setup({
      onOpen: "drawer_opened",
      onClose: "drawer_closed",
      onToggle: "drawer_toggled",
    });

    click(toggle);

    expect(pushEvent).toHaveBeenCalledWith("drawer_opened", { id: "drawer", open: true });
    expect(pushEvent).toHaveBeenCalledWith("drawer_toggled", { id: "drawer", open: true });

    pushEvent.mockClear();
    click(close);

    expect(pushEvent).toHaveBeenCalledWith("drawer_closed", { id: "drawer", open: false });
    expect(pushEvent).toHaveBeenCalledWith("drawer_toggled", { id: "drawer", open: false });
    hook.destroyed();
    mounted.splice(mounted.indexOf(hook), 1);
  });

  it("lets commands open, close, and toggle", () => {
    const { el, toggle, close } = setup();

    dispatchCommand(el, "drawer", "open");
    expect(el.dataset.state).toBe("open");

    dispatchCommand(el, "drawer", "toggle");
    expect(el.dataset.state).toBe("closed");

    dispatchCommand(el, "drawer", "open");
    dispatchCommand(el, "drawer", "close");
    expect(el.dataset.state).toBe("closed");

    expect(toggle.getAttribute("aria-expanded")).toBe("false");
    expect(close.getAttribute("aria-label")).toBe("Close");
  });

  it("closes when the viewport leaves the collapsed breakpoint", () => {
    const media = {
      matches: true,
      media: "(max-width: 47.999rem)",
      addEventListener: vi.fn(),
      removeEventListener: vi.fn(),
    };

    vi.stubGlobal(
      "matchMedia",
      vi.fn(() => media),
    );

    const { el, toggle, close } = setup({ collapse: "md" });

    click(toggle);
    expect(el.dataset.state).toBe("open");

    const listener = media.addEventListener.mock.calls[0]?.[1] as (
      event: MediaQueryListEvent,
    ) => void;
    media.matches = false;
    listener({ matches: false } as MediaQueryListEvent);

    expect(el.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(close);
    vi.unstubAllGlobals();
  });

  it("closes on live navigation", () => {
    const { el, toggle } = setup();

    click(toggle);
    document.dispatchEvent(new Event("phx:page-loading-start"));

    expect(el.dataset.state).toBe("closed");
  });

  it("dismisses a side drawer past the close threshold", () => {
    const { el, toggle, panel } = setup({ side: "end" });

    click(toggle);
    pointer("pointerdown", panel, 100, 200);
    pointer("pointermove", window, 220, 200);
    pointer("pointerup", window, 220, 200);

    expect(el.dataset.state).toBe("closed");
  });

  it("snaps a bottom drawer to the nearest point", () => {
    const { el, toggle, panel } = setup({
      side: "bottom",
      drag: "snap",
      snapPoints: [0.35, 0.7],
    });

    click(toggle);
    expect(panel.style.getPropertyValue("--_fl-drawer-height")).toBe(
      `${Math.round(0.7 * innerHeight)}px`,
    );

    const handle = panel.querySelector<HTMLElement>('[data-part="handle"]') as HTMLElement;
    pointer("pointerdown", handle, 160, 500);
    pointer("pointermove", window, 160, 400);
    pointer("pointerup", window, 160, 420);

    expect(el.dataset.state).toBe("open");
    expect(panel.style.getPropertyValue("--_fl-drawer-height")).not.toBe("");
  });

  it("closes a snapped drawer dragged below the smallest point", () => {
    const { el, toggle, panel } = setup({
      side: "bottom",
      drag: "snap",
      snapPoints: [0.35, 0.7],
    });

    click(toggle);
    const handle = panel.querySelector<HTMLElement>('[data-part="handle"]') as HTMLElement;

    pointer("pointerdown", handle, 160, 500);
    pointer("pointermove", window, 160, 1000);
    pointer("pointerup", window, 160, 1000);

    expect(el.dataset.state).toBe("closed");
  });

  it("fades the scrim as a side drawer is dragged", () => {
    const { el, toggle, panel } = setup({ side: "end" });

    click(toggle);
    pointer("pointerdown", panel, 100, 200);
    pointer("pointermove", window, 140, 200);

    // The 320px panel closes past 25%, so 40px is halfway to dismissal.
    expect(Number(el.style.getPropertyValue("--_fl-drawer-backdrop-opacity"))).toBeCloseTo(0.5, 5);

    pointer("pointercancel", window, 140, 200);
    expect(el.style.getPropertyValue("--_fl-drawer-backdrop-opacity")).toBe("1");
  });

  it("fades a sheet to zero at the close threshold and keeps the resting value", () => {
    const { el, toggle, panel } = setup({
      side: "bottom",
      drag: "snap",
      snapPoints: [0.35, 0.7],
    });

    click(toggle);
    const handle = panel.querySelector<HTMLElement>('[data-part="handle"]') as HTMLElement;
    const opacity = () => Number(el.style.getPropertyValue("--_fl-drawer-backdrop-opacity"));

    pointer("pointerdown", handle, 160, 500);
    pointer("pointermove", window, 160, 870);

    expect(opacity()).toBeGreaterThan(0);
    expect(opacity()).toBeLessThan(1);

    pointer("pointermove", window, 160, 1000);
    expect(opacity()).toBe(0);

    pointer("pointermove", window, 160, 870);
    pointer("pointerup", window, 160, 870);

    expect(panel.style.getPropertyValue("--_fl-drawer-height")).toBe(
      `${Math.round(0.35 * innerHeight)}px`,
    );

    expect(opacity()).toBeCloseTo(0.2, 2);
  });

  it("drags a vertical drawer from the header when the handle is hidden", () => {
    const { el, toggle, panel } = setup({
      side: "bottom",
      drag: "snap",
      showHandle: false,
    });

    click(toggle);
    const header = panel.querySelector<HTMLElement>('[data-part="header"]') as HTMLElement;

    pointer("pointerdown", header, 160, 500);
    pointer("pointermove", window, 160, 700);

    expect(el.hasAttribute("data-dragging")).toBe(true);

    pointer("pointerup", window, 160, 700);
    expect(el.dataset.state).toBe("open");
  });

  it("cleans up on destroy", () => {
    const { hook, toggle } = setup();

    click(toggle);
    hook.destroyed();
    mounted.splice(mounted.indexOf(hook), 1);

    expect(document.documentElement.style.overflow).toBe("");
  });

  it("uses role none while the drawer is in flow", () => {
    const { el } = setup({ collapse: "never" });

    expect(el.dataset.state).toBe("closed");
    expect(el.getAttribute("role")).toBe("none");
    expect(el.hasAttribute("open")).toBe(false);
  });

  it("uses role none above a collapse breakpoint", () => {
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

    const { el } = setup({ collapse: "lg" });

    expect(el.getAttribute("role")).toBe("none");
    expect(el.hasAttribute("aria-modal")).toBe(false);
    vi.unstubAllGlobals();
  });

  it("accounts for offset when calculating snap heights", () => {
    const { panel, toggle } = setup({
      side: "bottom",
      drag: "snap",
      offset: 12,
      snapPoints: [0.5],
    });

    click(toggle);

    expect(panel.style.getPropertyValue("--_fl-drawer-height")).toBe(
      `${Math.round(0.5 * (innerHeight - 24))}px`,
    );
  });

  it("accounts for the inset gutter when calculating snap heights", () => {
    const { el, panel, toggle } = setup({
      side: "bottom",
      drag: "snap",
      snapPoints: [0.5],
    });
    el.style.setProperty("--fl-drawer-inset", "20px");

    click(toggle);

    expect(panel.style.getPropertyValue("--_fl-drawer-height")).toBe(
      `${Math.round(0.5 * (innerHeight - 40))}px`,
    );
  });

  it("ignores the resolved edge position when measuring the available height", () => {
    const { panel, toggle } = setup({
      side: "bottom",
      drag: "snap",
      snapPoints: [0.5],
    });

    // Browsers resolve `inset-block-start` to the panel's used position; only the gutter shrinks.
    panel.style.setProperty("inset-block-start", "300px");
    panel.style.setProperty("inset-block-end", "0px");

    click(toggle);

    expect(panel.style.getPropertyValue("--_fl-drawer-height")).toBe(
      `${Math.round(0.5 * innerHeight)}px`,
    );
  });

  it("hands top-layer ownership to a modal opened above a sheet", () => {
    const { el, toggle } = setup({ modal: false });
    click(toggle);

    const modalEl = document.createElement("dialog");
    modalEl.id = "stack-modal";
    modalEl.dataset.element = "modal";
    modalEl.dataset.part = "root";
    modalEl.dataset.opened = "false";
    modalEl.dataset.state = "closed";
    modalEl.setAttribute("data-close-on-esc", "");
    modalEl.setAttribute("data-close-on-backdrop", "");
    modalEl.setAttribute("data-lock-scroll", "");
    modalEl.innerHTML = `
      <div data-part="content" tabindex="-1">
        <button id="modal-inside">Inside</button>
      </div>
    `;
    document.body.append(modalEl);

    const modal = new Modal({ isDead: false, liveSocket: {} } as never, modalEl);
    openModals.push(modal);
    modal.mounted();

    dispatchCommand(modalEl, "modal", "open");

    expect(modalEl.dataset.state).toBe("open");
    expect(el.dataset.state).toBe("open");
    expect(isTopOverlay(modalEl)).toBe(true);
    expect(isTopOverlay(el)).toBe(false);

    dispatchCommand(modalEl, "modal", "close");

    expect(isTopOverlay(el)).toBe(true);
  });
});
