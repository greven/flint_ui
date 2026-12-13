import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { Toaster } from "./toaster";

interface ToastOptions {
  id: string;
  duration?: number | null;
  flashKey?: string;
  onDismiss?: string;
  dismissParams?: Record<string, unknown>;
  dismissible?: boolean;
  hideOnDismiss?: boolean;
  swipe?: boolean;
  action?: "event" | "link" | "dismiss";
  actionDismiss?: boolean;
}

function toastMarkup(options: ToastOptions): string {
  const {
    id,
    duration = 3000,
    flashKey,
    onDismiss,
    dismissParams,
    dismissible = true,
    hideOnDismiss = false,
    swipe = false,
    action,
    actionDismiss = true,
  } = options;

  const attrs = [
    `id="${id}"`,
    `data-element="toast"`,
    `data-part="root"`,
    `data-state="open"`,
    duration === null ? "" : `data-duration="${duration}"`,
    flashKey ? `data-flash-key="${flashKey}"` : "",
    onDismiss ? `data-on-dismiss="${onDismiss}"` : "",
    dismissParams ? `data-dismiss-params='${JSON.stringify(dismissParams)}'` : "",
    dismissible ? "data-dismissible" : "",
    hideOnDismiss ? "data-hide-on-dismiss" : "",
    swipe ? "data-swipe" : "",
  ]
    .filter(Boolean)
    .join(" ");

  const actionMarkup = action
    ? `<button data-element="button" data-part="root" data-toast-action="${action}" data-toast-dismiss="${actionDismiss}">Undo</button>`
    : "";

  const timerMarkup =
    duration === null
      ? ""
      : `<div data-part="timer" aria-hidden="true"><span data-part="timer-fill"></span></div>`;

  return `
    <div ${attrs}>
      <div data-part="content">
        <div data-part="body">Message</div>
        ${actionMarkup}
      </div>
      ${timerMarkup}
      <button data-element="close_button" data-part="close" type="button" aria-label="Dismiss"></button>
    </div>
  `;
}

interface Layout {
  rootTop?: number;
  offsets?: Record<string, number>;
  heights?: Record<string, number>;
}

interface AnimationCall {
  el: HTMLElement;
  keyframes: Keyframe[];
  options: KeyframeAnimationOptions;
}

let layout: Required<Layout> = { rootTop: 0, offsets: {}, heights: {} };
let animations: AnimationCall[] = [];
let originalAnimate: PropertyDescriptor | undefined;
let originalOffsetTop: PropertyDescriptor | undefined;
let originalOffsetHeight: PropertyDescriptor | undefined;

function setLayout(next: Layout) {
  layout = {
    rootTop: next.rootTop ?? layout.rootTop,
    offsets: { ...layout.offsets, ...next.offsets },
    heights: { ...layout.heights, ...next.heights },
  };
}

function recordAnimations() {
  animations = [];
  originalAnimate = Object.getOwnPropertyDescriptor(HTMLElement.prototype, "animate");
  Object.defineProperty(HTMLElement.prototype, "animate", {
    configurable: true,
    value: function animate(
      this: HTMLElement,
      keyframes: Keyframe[],
      options: KeyframeAnimationOptions,
    ) {
      const animation = { cancel: vi.fn(), finished: Promise.resolve() };
      animations.push({ el: this, keyframes, options });
      return animation as unknown as Animation;
    },
  });
}

function setup(
  options: {
    max?: number;
    pause?: boolean;
    stack?: boolean;
    toasts?: ToastOptions[];
    layout?: Layout;
  } = {},
) {
  const {
    max = 4,
    pause = true,
    stack = false,
    toasts = [{ id: "toast-a", flashKey: "flint_toast:a" }],
    layout: initialLayout,
  } = options;

  setLayout(initialLayout ?? {});

  document.body.innerHTML = `
    <div
      id="toaster"
      data-element="toaster"
      data-part="root"
      data-position="top-end"
      data-max="${max}"
      ${pause ? "data-pause-on-hover" : ""}
      ${stack ? "data-stack" : ""}
    >
      ${toasts.map(toastMarkup).join("")}
      <div data-part="client-toasts" phx-update="ignore"></div>
      <template data-toast-template="copied">
        <div
          id="template-copied"
          data-element="toast"
          data-part="root"
          data-state="open"
          data-duration="1500"
        >
          <div data-part="content"><div data-part="body">Copied</div></div>
          <div data-part="timer" aria-hidden="true"><span data-part="timer-fill"></span></div>
        </div>
      </template>
    </div>
  `;

  const el = document.getElementById("toaster") as HTMLElement;
  el.getBoundingClientRect = () => ({ top: layout.rootTop }) as DOMRect;
  const view = { isDead: false, liveSocket: {} };
  const hook = new Toaster(view as never, el);
  const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

  hook.mounted();

  return { el, hook, pushEvent };
}

function toast(id: string): HTMLElement {
  return document.getElementById(id) as HTMLElement;
}

function click(target: Element) {
  target.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
}

function enterAnimation(playState: string, cancel: () => void): Animation {
  return {
    animationName: "fl-pop-in",
    playState,
    cancel,
    finished: Promise.resolve(),
  } as unknown as Animation;
}

beforeEach(() => {
  vi.useFakeTimers();
  layout = { rootTop: 0, offsets: {}, heights: {} };

  // jsdom has no layout; stub the geometry the hook reads (`offsetTop`, `offsetHeight`).
  originalOffsetTop = Object.getOwnPropertyDescriptor(HTMLElement.prototype, "offsetTop");
  Object.defineProperty(HTMLElement.prototype, "offsetTop", {
    configurable: true,
    get(this: HTMLElement) {
      return layout.offsets[this.id] ?? 0;
    },
  });

  originalOffsetHeight = Object.getOwnPropertyDescriptor(HTMLElement.prototype, "offsetHeight");
  Object.defineProperty(HTMLElement.prototype, "offsetHeight", {
    configurable: true,
    get(this: HTMLElement) {
      return layout.heights[this.id] ?? 0;
    },
  });
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
  document.body.innerHTML = "";

  if (originalAnimate) {
    Object.defineProperty(HTMLElement.prototype, "animate", originalAnimate);
    originalAnimate = undefined;
  } else {
    delete (HTMLElement.prototype as { animate?: unknown }).animate;
  }

  if (originalOffsetTop) {
    Object.defineProperty(HTMLElement.prototype, "offsetTop", originalOffsetTop);
    originalOffsetTop = undefined;
  }

  if (originalOffsetHeight) {
    Object.defineProperty(HTMLElement.prototype, "offsetHeight", originalOffsetHeight);
    originalOffsetHeight = undefined;
  }

  animations = [];
  vi.restoreAllMocks();
});

describe("Toaster hook", () => {
  it("dismisses a timed toast through lv:clear-flash", () => {
    const { pushEvent } = setup();

    vi.advanceTimersByTime(2999);
    expect(pushEvent).not.toHaveBeenCalled();

    vi.advanceTimersByTime(1);
    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:a" });
    expect(toast("toast-a").getAttribute("data-state")).toBe("closing");
  });

  it("does not start a timer for a persistent toast", () => {
    const { pushEvent } = setup({ toasts: [{ id: "toast-a", duration: null }] });

    vi.advanceTimersByTime(60_000);
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("pauses all timers while the pointer is over the stack", () => {
    const { el, pushEvent } = setup();

    vi.advanceTimersByTime(2000);
    el.dispatchEvent(new MouseEvent("pointerover", { bubbles: true }));
    expect(el.hasAttribute("data-paused")).toBe(true);

    vi.advanceTimersByTime(5000);
    expect(pushEvent).not.toHaveBeenCalled();

    el.dispatchEvent(new MouseEvent("pointerout", { bubbles: true }));
    expect(el.hasAttribute("data-paused")).toBe(false);

    vi.advanceTimersByTime(999);
    expect(pushEvent).not.toHaveBeenCalled();
    vi.advanceTimersByTime(1);
    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("pauses while focus is inside and resumes on focusout", () => {
    const { pushEvent } = setup();
    const close = toast("toast-a").querySelector('[data-part="close"]') as HTMLElement;

    vi.advanceTimersByTime(2000);
    close.dispatchEvent(new FocusEvent("focusin", { bubbles: true }));
    vi.advanceTimersByTime(2000);
    expect(pushEvent).not.toHaveBeenCalled();

    close.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));
    vi.advanceTimersByTime(1000);
    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("pauses while the tab is hidden", () => {
    const { pushEvent } = setup();
    const hidden = vi.spyOn(document, "hidden", "get").mockReturnValue(true);

    document.dispatchEvent(new Event("visibilitychange"));
    vi.advanceTimersByTime(10_000);
    expect(pushEvent).not.toHaveBeenCalled();

    hidden.mockReturnValue(false);
    document.dispatchEvent(new Event("visibilitychange"));
    vi.advanceTimersByTime(3000);
    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("dismisses the oldest toast beyond the visible cap", () => {
    const { pushEvent } = setup({
      max: 2,
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a" },
        { id: "toast-b", flashKey: "flint_toast:b" },
        { id: "toast-c", flashKey: "flint_toast:c" },
      ],
    });

    expect(toast("toast-a").getAttribute("data-state")).toBe("closing");
    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:a" });
    expect(toast("toast-b").getAttribute("data-state")).toBe("open");
  });

  it("closes on the close button without a server round trip", () => {
    const { pushEvent } = setup({ toasts: [{ id: "toast-a" }] });

    click(toast("toast-a").querySelector('[data-part="close"]') as Element);

    expect(pushEvent).not.toHaveBeenCalled();
    vi.advanceTimersByTime(200);
    expect(document.getElementById("toast-a")).toBeNull();
  });

  it("pushes the configured on_dismiss event with the reason and params", () => {
    const { pushEvent } = setup({
      toasts: [
        {
          id: "toast-a",
          duration: 1000,
          onDismiss: "toast_closed",
          dismissParams: { source: "upload" },
        },
      ],
    });

    vi.advanceTimersByTime(1000);

    expect(pushEvent).toHaveBeenCalledWith("toast_closed", {
      source: "upload",
      id: "toast-a",
      reason: "timeout",
    });
  });

  it("dismisses an event action but not a link action", () => {
    const { pushEvent } = setup({
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a", action: "event" },
        { id: "toast-b", flashKey: "flint_toast:b", action: "link" },
      ],
    });

    click(toast("toast-a").querySelector("[data-toast-action]") as Element);
    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:a" });

    pushEvent.mockClear();
    click(toast("toast-b").querySelector("[data-toast-action]") as Element);
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("respects dismiss=false on an action", () => {
    const { pushEvent } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a", action: "event", actionDismiss: false }],
    });

    click(toast("toast-a").querySelector("[data-toast-action]") as Element);
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("hides connection notices instead of removing them", () => {
    const { pushEvent } = setup({
      toasts: [{ id: "client-error", hideOnDismiss: true }],
    });

    click(toast("client-error").querySelector('[data-part="close"]') as Element);

    expect(pushEvent).not.toHaveBeenCalled();
    expect(toast("client-error").hidden).toBe(true);
    expect(document.getElementById("client-error")).not.toBeNull();
  });

  it("dismisses the focused toast on Escape", () => {
    const { pushEvent } = setup({
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a" },
        { id: "toast-b", flashKey: "flint_toast:b" },
      ],
    });

    const close = toast("toast-a").querySelector('[data-part="close"]') as HTMLElement;
    close.focus();
    close.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }));

    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:a" });
  });

  it("dismisses through the fl:toast:dismiss client event", () => {
    const { pushEvent } = setup();

    toast("toast-a").dispatchEvent(
      new CustomEvent("fl:toast:dismiss", {
        bubbles: true,
        detail: { reason: "manual" },
      }),
    );

    expect(toast("toast-a").getAttribute("data-state")).toBe("closing");
    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:a" });
  });

  it("resolves a logical toast id in the dismissal detail", () => {
    const { el, pushEvent } = setup({
      toasts: [{ id: "flint-toast-b", flashKey: "flint_toast:b" }],
    });

    el.dispatchEvent(
      new CustomEvent("fl:toast:dismiss", {
        bubbles: true,
        detail: { id: "b", reason: "manual" },
      }),
    );

    expect(toast("flint-toast-b").getAttribute("data-state")).toBe("closing");
    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:b" });
  });

  it("clones a named template into the client slot and dismisses it locally", () => {
    const { el, pushEvent } = setup();
    const template = el.querySelector('[data-toast-template="copied"]') as HTMLTemplateElement;

    template.dispatchEvent(
      new CustomEvent("fl:toast:show", {
        bubbles: true,
        detail: { template: "copied" },
      }),
    );

    const clone = el.querySelector(
      '[data-part="client-toasts"] [data-element="toast"]',
    ) as HTMLElement;

    expect(clone).not.toBeNull();
    expect(clone.id).toMatch(/^flint-toast-copied-/);
    expect(clone.hasAttribute("data-flash-key")).toBe(false);

    vi.advanceTimersByTime(1500);
    expect(clone.getAttribute("data-state")).toBe("closing");

    vi.advanceTimersByTime(200);
    expect(document.getElementById(clone.id)).toBeNull();
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("restarts the countdown fill only when the duration changes", () => {
    const { hook } = setup();
    const before = toast("toast-a").querySelector('[data-part="timer-fill"]');

    hook.updated();
    expect(toast("toast-a").querySelector('[data-part="timer-fill"]')).toBe(before);

    toast("toast-a").setAttribute("data-duration", "5000");
    hook.updated();
    expect(toast("toast-a").querySelector('[data-part="timer-fill"]')).not.toBe(before);
  });

  it("seeks a replayed countdown fill back to the timer's elapsed time", () => {
    const { hook } = setup();
    const fill = toast("toast-a").querySelector('[data-part="timer-fill"]') as HTMLElement;
    const animation = { animationName: "fl-toast-timer", currentTime: 0 };
    Object.defineProperty(fill, "getAnimations", {
      configurable: true,
      value: () => [animation],
    });

    vi.advanceTimersByTime(1200);
    hook.updated();

    expect(animation.currentTime).toBe(1200);
  });

  it("keeps the pre-pause time when seeking after a resume", () => {
    const { el, hook } = setup({ toasts: [{ id: "toast-a", duration: 5000 }] });
    const fill = toast("toast-a").querySelector('[data-part="timer-fill"]') as HTMLElement;
    const animation = { animationName: "fl-toast-timer", currentTime: 0 };
    Object.defineProperty(fill, "getAnimations", {
      configurable: true,
      value: () => [animation],
    });

    vi.advanceTimersByTime(2000);
    el.dispatchEvent(new MouseEvent("pointerover", { bubbles: true }));
    vi.advanceTimersByTime(5000);
    el.dispatchEvent(new MouseEvent("pointerout", { bubbles: true }));
    vi.advanceTimersByTime(1000);

    hook.updated();

    expect(animation.currentTime).toBe(3000);
  });

  it("seeks the fill when the browser replays its animation", () => {
    setup();
    const fill = toast("toast-a").querySelector('[data-part="timer-fill"]') as HTMLElement;
    const animation = { animationName: "fl-toast-timer", currentTime: 0 };
    Object.defineProperty(fill, "getAnimations", {
      configurable: true,
      value: () => [animation],
    });

    vi.advanceTimersByTime(1500);

    const restart = new Event("animationstart", { bubbles: true });
    Object.defineProperty(restart, "animationName", { value: "fl-toast-timer" });
    fill.dispatchEvent(restart);

    expect(animation.currentTime).toBe(1500);
  });

  it("dismisses a toast swiped past the threshold", () => {
    const { pushEvent } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a", swipe: true }],
    });
    const toastEl = toast("toast-a");

    toastEl.dispatchEvent(
      new MouseEvent("pointerdown", { bubbles: true, cancelable: true, clientX: 200, clientY: 10 }),
    );
    toastEl.dispatchEvent(
      new MouseEvent("pointermove", { bubbles: true, cancelable: true, clientX: 80, clientY: 12 }),
    );
    toastEl.dispatchEvent(
      new MouseEvent("pointerup", { bubbles: true, cancelable: true, clientX: 80, clientY: 12 }),
    );

    expect(toastEl.getAttribute("data-state")).toBe("closing");
    expect(pushEvent).toHaveBeenCalledWith("lv:clear-flash", { key: "flint_toast:a" });
  });

  it("snaps a short swipe back without dismissing", () => {
    const { pushEvent } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a", swipe: true }],
    });
    const toastEl = toast("toast-a");

    toastEl.dispatchEvent(
      new MouseEvent("pointerdown", { bubbles: true, cancelable: true, clientX: 200, clientY: 10 }),
    );
    toastEl.dispatchEvent(
      new MouseEvent("pointermove", { bubbles: true, cancelable: true, clientX: 170, clientY: 12 }),
    );
    toastEl.dispatchEvent(
      new MouseEvent("pointerup", { bubbles: true, cancelable: true, clientX: 170, clientY: 12 }),
    );

    expect(toastEl.getAttribute("data-state")).toBe("open");
    expect(toastEl.style.transform).toBe("");
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("does not duplicate timers when the server re-renders the stack", () => {
    const { hook, pushEvent } = setup();

    hook.updated();
    hook.updated();
    vi.advanceTimersByTime(3000);

    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("restarts a timer when the duration changes and keeps it on a text update", () => {
    const { hook, pushEvent } = setup();

    vi.advanceTimersByTime(2000);
    toast("toast-a").setAttribute("data-duration", "5000");
    hook.updated();

    vi.advanceTimersByTime(3000);
    expect(pushEvent).not.toHaveBeenCalled();
    vi.advanceTimersByTime(2000);
    expect(pushEvent).toHaveBeenCalledTimes(1);
  });

  it("pins a dismissed toast out of flow and fades it in place", () => {
    setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a" }],
      layout: { rootTop: 700, offsets: { "toast-a": 0 } },
    });

    click(toast("toast-a").querySelector('[data-part="close"]') as Element);

    const dismissed = toast("toast-a");
    expect(dismissed.getAttribute("data-state")).toBe("closing");
    expect(dismissed.style.position).toBe("fixed");
    expect(dismissed.classList.contains("fl-toast-exit")).toBe(true);
    // `phx-remove` toggles `fl-toast-leave`, so the hook owns a class it never touches.
    expect(dismissed.classList.contains("fl-toast-leave")).toBe(false);
  });

  it("pins a cap dismissal where the toast was before the patch", () => {
    const { el, hook } = setup({
      max: 2,
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a" },
        { id: "toast-b", flashKey: "flint_toast:b" },
      ],
      layout: { rootTop: 700, offsets: { "toast-a": 0, "toast-b": 64 } },
    });

    // The new toast pushes the stack up; the outgoing toast must not jump to its slot.
    el.insertAdjacentHTML("beforeend", toastMarkup({ id: "toast-c", flashKey: "flint_toast:c" }));
    setLayout({ rootTop: 636, offsets: { "toast-c": 128 } });
    hook.updated();

    const dismissed = toast("toast-a");
    expect(dismissed.getAttribute("data-state")).toBe("closing");
    expect(dismissed.style.position).toBe("fixed");
    expect(dismissed.style.top).toBe("700px");
  });

  it("does not cancel the enter animation of a new toast", () => {
    const { el, hook } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a" }],
    });
    el.insertAdjacentHTML("beforeend", toastMarkup({ id: "toast-b", flashKey: "flint_toast:b" }));

    const cancel = vi.fn();
    const entering = enterAnimation("running", cancel);
    toast("toast-b").getAnimations = () => [entering];

    hook.updated();

    expect(cancel).not.toHaveBeenCalled();
  });

  it("cancels a replayed enter animation on an existing toast", () => {
    const { hook } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a" }],
    });

    const cancel = vi.fn();
    const replay = enterAnimation("pending", cancel);
    toast("toast-a").getAnimations = () => [replay];

    hook.updated();

    expect(cancel).toHaveBeenCalled();
    expect(toast("toast-a").classList.contains("fl-toast-settled")).toBe(true);
  });

  it("glides the visible toasts when a new toast grows a bottom-anchored stack", () => {
    const { el, hook } = setup({
      max: 4,
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a" },
        { id: "toast-b", flashKey: "flint_toast:b" },
      ],
      layout: { rootTop: 700, offsets: { "toast-a": 0, "toast-b": 64 } },
    });
    recordAnimations();

    // The stack grows upward: the root's top moves up a slot, then a new toast enters.
    el.insertAdjacentHTML("beforeend", toastMarkup({ id: "toast-c", flashKey: "flint_toast:c" }));
    setLayout({ rootTop: 636, offsets: { "toast-c": 128 } });
    hook.updated();

    expect(animations.map((call) => call.el.id)).toEqual(["toast-a", "toast-b"]);
    for (const call of animations) {
      expect(call.keyframes[0]?.transform).toBe("translateY(64px)");
      expect(call.keyframes[1]?.transform).toBe("translateY(0)");
      expect(call.options.duration).toBe(200);
    }
  });

  it("glides the visible toasts when one is removed", () => {
    const { hook } = setup({
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a" },
        { id: "toast-b", flashKey: "flint_toast:b" },
      ],
      layout: { rootTop: 700, offsets: { "toast-a": 0, "toast-b": 64 } },
    });
    recordAnimations();

    toast("toast-a").remove();
    setLayout({ offsets: { "toast-b": 0 } });
    hook.updated();

    expect(animations).toHaveLength(1);
    const [shift] = animations;
    expect(shift?.el.id).toBe("toast-b");
    expect(shift?.keyframes[0]?.transform).toBe("translateY(64px)");
  });

  it("does not animate when the stack did not move", () => {
    const { hook } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a" }],
      layout: { rootTop: 700, offsets: { "toast-a": 0 } },
    });
    recordAnimations();

    hook.updated();
    hook.updated();

    expect(animations).toHaveLength(0);
  });

  it("skips the shift animation when motion is reduced", () => {
    const { el, hook } = setup({
      toasts: [{ id: "toast-a", flashKey: "flint_toast:a" }],
      layout: { rootTop: 700, offsets: { "toast-a": 0 } },
    });
    recordAnimations();
    vi.stubGlobal("matchMedia", vi.fn().mockReturnValue({ matches: true }));

    el.insertAdjacentHTML("beforeend", toastMarkup({ id: "toast-b", flashKey: "flint_toast:b" }));
    setLayout({ rootTop: 636, offsets: { "toast-a": 0, "toast-b": 64 } });
    hook.updated();

    expect(animations).toHaveLength(0);
  });
});

function stubGap(gap = "8px") {
  vi.spyOn(window, "getComputedStyle").mockImplementation(
    () =>
      ({ gap, transform: "none", getPropertyValue: () => "" }) as unknown as CSSStyleDeclaration,
  );
}

describe("stacked deck", () => {
  const three = [{ id: "toast-a" }, { id: "toast-b" }, { id: "toast-c" }];

  it("measures the deck from the newest toast and writes each depth", () => {
    stubGap("8px");
    const { el } = setup({
      stack: true,
      toasts: three,
      layout: { heights: { "toast-a": 70, "toast-b": 60, "toast-c": 50 } },
    });

    expect(el.hasAttribute("data-stack-ready")).toBe(true);

    const front = toast("toast-c");
    expect(front.getAttribute("data-stack-depth")).toBe("0");
    expect(front.hasAttribute("data-stack-front")).toBe(true);
    expect(front.style.getPropertyValue("--_fl-toast-depth")).toBe("0");
    expect(front.style.getPropertyValue("--_fl-toast-expanded-y")).toBe("0px");
    expect(front.style.zIndex).toBe("3");

    const middle = toast("toast-b");
    expect(middle.getAttribute("data-stack-depth")).toBe("1");
    expect(middle.hasAttribute("data-stack-front")).toBe(false);
    expect(middle.style.getPropertyValue("--_fl-toast-expanded-y")).toBe("58px");
    expect(middle.style.zIndex).toBe("2");

    const oldest = toast("toast-a");
    expect(oldest.getAttribute("data-stack-depth")).toBe("2");
    expect(oldest.style.getPropertyValue("--_fl-toast-expanded-y")).toBe("126px");
    expect(oldest.style.zIndex).toBe("1");

    expect(el.style.getPropertyValue("--_fl-toaster-expanded-height")).toBe("196px");
  });

  it("re-flows the depths when the front toast is dismissed", () => {
    stubGap("8px");
    const { hook } = setup({
      stack: true,
      toasts: [{ id: "toast-a" }, { id: "toast-b" }],
      layout: { heights: { "toast-a": 68, "toast-b": 64 } },
    });

    click(toast("toast-b").querySelector('[data-part="close"]') as Element);
    hook.updated();

    expect(toast("toast-b").style.position).toBe("");
    expect(toast("toast-a").hasAttribute("data-stack-front")).toBe(true);
    expect(toast("toast-a").style.getPropertyValue("--_fl-toast-expanded-y")).toBe("0px");
    expect(toast("toast-a").style.zIndex).toBe("1");
  });

  it("keeps a dismissed toast gone when a patch restores its open state", () => {
    stubGap();
    const { hook } = setup({
      stack: true,
      toasts: [
        { id: "toast-a", flashKey: "flint_toast:a" },
        { id: "toast-b", flashKey: "flint_toast:b" },
      ],
    });
    const dismissed = toast("toast-b");

    click(dismissed.querySelector('[data-part="close"]') as Element);
    expect(dismissed.getAttribute("data-state")).toBe("closing");
    expect(dismissed.hidden).toBe(false);

    // The server has not processed lv:clear-flash yet and renders it open.
    dismissed.setAttribute("data-state", "open");
    dismissed.classList.remove("fl-toast-exit");
    hook.updated();

    expect(dismissed.getAttribute("data-state")).toBe("closing");
    expect(dismissed.classList.contains("fl-toast-exit")).toBe(true);
    expect(dismissed.hidden).toBe(true);
    expect(toast("toast-a").hasAttribute("data-stack-front")).toBe(true);
  });

  it("lets a hide-on-dismiss notice be shown again", () => {
    const { hook } = setup({
      toasts: [{ id: "client-error", hideOnDismiss: true }],
    });
    const notice = toast("client-error");

    click(notice.querySelector('[data-part="close"]') as Element);
    expect(notice.hidden).toBe(true);

    notice.hidden = false;
    notice.setAttribute("data-state", "open");
    hook.updated();

    expect(notice.hidden).toBe(false);
    expect(notice.getAttribute("data-state")).toBe("open");
  });

  it("fans out on hover and tucks back on leave", () => {
    stubGap();
    const { el } = setup({ stack: true, toasts: three });

    expect(el.hasAttribute("data-expanded")).toBe(false);

    toast("toast-c").dispatchEvent(new MouseEvent("pointerover", { bubbles: true }));
    expect(el.hasAttribute("data-expanded")).toBe(true);

    el.dispatchEvent(new MouseEvent("pointerout", { bubbles: true }));
    expect(el.hasAttribute("data-expanded")).toBe(false);
  });

  it("stays fanned while focus is inside after the pointer leaves", () => {
    stubGap();
    const { el } = setup({ stack: true, toasts: three });
    const close = toast("toast-b").querySelector('[data-part="close"]') as HTMLElement;

    close.dispatchEvent(new FocusEvent("focusin", { bubbles: true }));
    el.dispatchEvent(new MouseEvent("pointerout", { bubbles: true }));
    expect(el.hasAttribute("data-expanded")).toBe(true);

    close.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));
    expect(el.hasAttribute("data-expanded")).toBe(false);
  });

  it("keeps the deck fanned while a swipe is in progress", () => {
    stubGap();
    const { el } = setup({
      stack: true,
      toasts: [{ id: "toast-a", swipe: true }],
    });
    const toastEl = toast("toast-a");

    toastEl.dispatchEvent(
      new MouseEvent("pointerdown", { bubbles: true, cancelable: true, clientX: 200, clientY: 10 }),
    );
    el.dispatchEvent(new MouseEvent("pointerout", { bubbles: true }));
    expect(el.hasAttribute("data-expanded")).toBe(true);

    toastEl.dispatchEvent(
      new MouseEvent("pointerup", { bubbles: true, cancelable: true, clientX: 200, clientY: 10 }),
    );
    expect(el.hasAttribute("data-expanded")).toBe(false);
  });

  it("takes the swipe drag as a CSS input instead of an inline transform", () => {
    stubGap();
    setup({ stack: true, toasts: [{ id: "toast-a", swipe: true }] });
    const toastEl = toast("toast-a");

    toastEl.dispatchEvent(
      new MouseEvent("pointerdown", { bubbles: true, cancelable: true, clientX: 200, clientY: 10 }),
    );
    toastEl.dispatchEvent(
      new MouseEvent("pointermove", { bubbles: true, cancelable: true, clientX: 120, clientY: 12 }),
    );

    expect(toastEl.style.transform).toBe("");
    expect(toastEl.style.getPropertyValue("--_fl-toast-swipe-x")).toBe("-80px");
  });

  it("restores hook-managed geometry stripped by a LiveView patch", () => {
    stubGap("8px");
    const { el, hook } = setup({
      stack: true,
      toasts: [{ id: "toast-a" }, { id: "toast-b" }],
      layout: { heights: { "toast-a": 60, "toast-b": 50 } },
    });

    // morphdom removes attributes and inline styles the server did not render.
    el.removeAttribute("data-stack-ready");
    el.removeAttribute("data-expanded");
    const front = toast("toast-b");
    front.removeAttribute("data-stack-front");
    front.removeAttribute("data-stack-depth");
    front.style.removeProperty("--_fl-toast-depth");
    front.style.removeProperty("--_fl-toast-expanded-y");
    front.style.removeProperty("z-index");

    hook.updated();

    expect(el.hasAttribute("data-stack-ready")).toBe(true);
    expect(el.hasAttribute("data-stack-resync")).toBe(false);
    expect(front.hasAttribute("data-stack-front")).toBe(true);
    expect(front.getAttribute("data-stack-depth")).toBe("0");
    expect(front.style.getPropertyValue("--_fl-toast-expanded-y")).toBe("0px");
    expect(toast("toast-a").style.getPropertyValue("--_fl-toast-expanded-y")).toBe("58px");
  });

  it("re-asserts the paused hook when a patch strips it", () => {
    const { el, hook } = setup({ stack: true, toasts: three });

    el.dispatchEvent(new MouseEvent("pointerover", { bubbles: true }));
    expect(el.hasAttribute("data-paused")).toBe(true);

    el.removeAttribute("data-paused");
    hook.updated();

    expect(el.hasAttribute("data-paused")).toBe(true);
  });

  it("leaves the flat list alone when stack is off", () => {
    const { el } = setup({ stack: false, toasts: three });

    expect(el.hasAttribute("data-stack-ready")).toBe(false);
    expect(toast("toast-c").hasAttribute("data-stack-depth")).toBe(false);
  });

  it("removes the deck geometry when stack is turned off at runtime", () => {
    stubGap();
    const { el, hook } = setup({ stack: true, toasts: three });

    el.removeAttribute("data-stack");
    hook.updated();

    expect(el.hasAttribute("data-stack-ready")).toBe(false);
    expect(toast("toast-c").hasAttribute("data-stack-front")).toBe(false);
    expect(toast("toast-c").style.getPropertyValue("--_fl-toast-depth")).toBe("");
  });
});
