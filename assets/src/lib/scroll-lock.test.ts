import { afterEach, describe, expect, it } from "vitest";
import { lockScroll, resetScrollLock, unlockScroll } from "./scroll-lock";

function touchMove(target: EventTarget, touches = 1): Event {
  const event = new Event("touchmove", { bubbles: true, cancelable: true });
  Object.defineProperty(event, "touches", {
    value: Array.from({ length: touches }, () => ({})),
  });
  target.dispatchEvent(event);
  return event;
}

function makeScroller(): HTMLElement {
  const scroller = document.createElement("div");
  scroller.style.overflowY = "auto";
  Object.defineProperty(scroller, "scrollHeight", { configurable: true, value: 200 });
  Object.defineProperty(scroller, "clientHeight", { configurable: true, value: 100 });
  scroller.append(document.createElement("span"));
  document.body.append(scroller);
  return scroller;
}

afterEach(() => {
  resetScrollLock();
  document.body.innerHTML = "";
  document.body.removeAttribute("style");
  document.documentElement.removeAttribute("style");
});

describe("scroll lock", () => {
  it("locks and restores the page without moving the layout", () => {
    const root = document.documentElement;
    const body = document.body;

    lockScroll();
    expect(root.style.overflow).toBe("hidden");
    expect(body.style.position).toBe("");

    unlockScroll();
    expect(root.style.overflow).toBe("");
  });

  it("stays locked until the last holder releases it", () => {
    const root = document.documentElement;

    lockScroll();
    lockScroll();

    unlockScroll();
    expect(root.style.overflow).toBe("hidden");

    unlockScroll();
    expect(root.style.overflow).toBe("");
  });

  it("restores the previous inline styles", () => {
    const root = document.documentElement;
    root.style.overflow = "scroll";
    root.style.paddingRight = "4px";

    lockScroll();
    unlockScroll();

    expect(root.style.overflow).toBe("scroll");
    expect(root.style.paddingRight).toBe("4px");
  });

  it("locks a nested scroll container on its own", () => {
    const container = document.createElement("div");
    document.body.append(container);

    lockScroll(container);

    expect(container.style.overflow).toBe("hidden");
    expect(document.documentElement.style.overflow).toBe("");

    unlockScroll(container);
    expect(container.style.overflow).toBe("");
  });

  it("treats the body as the document root", () => {
    lockScroll(document.body);

    expect(document.documentElement.style.overflow).toBe("hidden");

    unlockScroll(document.body);
    expect(document.documentElement.style.overflow).toBe("");
  });

  it("cancels single-finger panning on the page while locked", () => {
    lockScroll();

    expect(touchMove(document.body).defaultPrevented).toBe(true);

    unlockScroll();
    expect(touchMove(document.body).defaultPrevented).toBe(false);
  });

  it("keeps scrolling inside a scrollable region", () => {
    const scroller = makeScroller();
    lockScroll();

    expect(touchMove(scroller.firstElementChild as Element).defaultPrevented).toBe(false);
    expect(touchMove(document.body).defaultPrevented).toBe(true);
  });

  it("keeps a horizontal scroller usable", () => {
    const scroller = document.createElement("div");
    scroller.style.overflowX = "auto";
    Object.defineProperty(scroller, "scrollWidth", { configurable: true, value: 400 });
    Object.defineProperty(scroller, "clientWidth", { configurable: true, value: 200 });
    scroller.append(document.createElement("span"));
    document.body.append(scroller);
    lockScroll();

    expect(touchMove(scroller.firstElementChild as Element).defaultPrevented).toBe(false);
  });

  it("keeps pinch-zoom available", () => {
    lockScroll();

    expect(touchMove(document.body, 2).defaultPrevented).toBe(false);
  });

  it("does not guard touch for a nested lock", () => {
    const container = document.createElement("div");
    document.body.append(container);

    lockScroll(container);

    expect(touchMove(document.body).defaultPrevented).toBe(false);
    unlockScroll(container);
  });

  it("ignores an unlock without a matching lock", () => {
    const root = document.documentElement;

    unlockScroll();

    expect(root.style.overflow).toBe("");
  });
});
