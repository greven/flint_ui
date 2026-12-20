import { describe, expect, it, vi } from "vitest";
import { FocusMemory, LocalStateOverlay, OwnedPresentation, TransientNodeRegistry } from "./patch";

describe("LocalStateOverlay", () => {
  const arrayRead = (value: string[]) => () => value;

  it("keeps a local overlay while patches echo the server baseline", () => {
    let server = ["a"];
    const overlay = new LocalStateOverlay(arrayRead(["a"]), {
      equals: (a, b) => a.join(",") === b.join(","),
    });
    const read = () => server;
    void read;

    overlay.setLocal(["b"]);
    expect(overlay.value).toEqual(["b"]);
    expect(overlay.hasLocalValue).toBe(true);

    const result = overlay.sync();
    expect(result).toEqual({ serverChanged: false, value: ["b"] });
    expect(overlay.serverValue).toEqual(["a"]);
  });

  it("drops the local overlay when the server baseline changes", () => {
    const source = { value: ["a"] };
    const overlay = new LocalStateOverlay(() => source.value, {
      equals: (a, b) => a.join(",") === b.join(","),
    });

    overlay.setLocal(["b"]);
    source.value = ["c"];

    expect(overlay.sync()).toEqual({ serverChanged: true, value: ["c"] });
    expect(overlay.hasLocalValue).toBe(false);
    expect(overlay.value).toEqual(["c"]);
  });

  it("clears local state with clearLocal", () => {
    const overlay = new LocalStateOverlay(() => "server");
    overlay.setLocal("local");
    overlay.clearLocal();
    expect(overlay.value).toBe("server");
  });
});

describe("OwnedPresentation", () => {
  it("reapplies owned styles and attributes after a patch overwrites them", () => {
    const el = document.createElement("div");
    document.body.append(el);
    const owned = new OwnedPresentation();

    owned.setStyle(el, "position", "fixed");
    owned.setAttribute(el, "data-state", "open");
    el.style.removeProperty("position");
    el.removeAttribute("data-state");

    owned.restore();
    expect(el.style.getPropertyValue("position")).toBe("fixed");
    expect(el.getAttribute("data-state")).toBe("open");
  });

  it("stops reapplying after clear and drops disconnected elements", () => {
    const el = document.createElement("div");
    document.body.append(el);
    const owned = new OwnedPresentation();
    owned.setStyle(el, "color", "red");
    owned.clear(el);
    el.style.removeProperty("color");
    owned.restore();
    expect(el.style.getPropertyValue("color")).toBe("");

    const gone = document.createElement("div");
    owned.setStyle(gone, "color", "blue");
    owned.restore();
  });
});

describe("TransientNodeRegistry", () => {
  it("acquires, finds, and releases nodes with cleanup", () => {
    const container = document.createElement("div");
    const node = document.createElement("div");
    const onRelease = vi.fn();
    const registry = new TransientNodeRegistry();

    registry.acquire(container, "toast-1", node, { append: true, onRelease });
    expect(registry.get(container, "toast-1")).toBe(node);
    expect(container.contains(node)).toBe(true);

    expect(registry.release(container, "toast-1")).toBe(true);
    expect(onRelease).toHaveBeenCalledWith(node);
    expect(registry.get(container, "toast-1")).toBeNull();
    expect(container.contains(node)).toBe(false);
  });

  it("releases all nodes for a container", () => {
    const container = document.createElement("div");
    const a = document.createElement("div");
    const b = document.createElement("div");
    const registry = new TransientNodeRegistry();

    registry.acquire(container, "a", a);
    registry.acquire(container, "b", b);
    registry.releaseAll(container);

    expect(registry.get(container, "a")).toBeNull();
    expect(registry.get(container, "b")).toBeNull();
  });
});

describe("FocusMemory", () => {
  it("restores focus after a patch drops it to the body", () => {
    const scope = document.createElement("div");
    const button = document.createElement("button");
    button.setAttribute("data-part", "trigger");
    button.setAttribute("data-value", "one");
    scope.append(button);
    document.body.append(scope);

    const memory = new FocusMemory();
    button.focus();
    memory.capture(document.activeElement, scope);

    button.blur();
    expect(document.activeElement).toBe(document.body);

    const replacement = document.createElement("button");
    replacement.setAttribute("data-part", "trigger");
    replacement.setAttribute("data-value", "one");
    scope.replaceChildren(replacement);

    expect(memory.restore()).toBe(true);
    expect(document.activeElement).toBe(replacement);
  });

  it("does not steal focus from another focused element", () => {
    const scope = document.createElement("div");
    const button = document.createElement("button");
    const other = document.createElement("button");
    scope.append(button);
    document.body.append(scope, other);

    const memory = new FocusMemory();
    button.focus();
    memory.capture(button, scope);

    other.focus();
    expect(memory.restore()).toBe(false);
    expect(document.activeElement).toBe(other);
  });

  it("ignores focus captured outside the scope", () => {
    const scope = document.createElement("div");
    const outside = document.createElement("button");
    document.body.append(scope, outside);

    const memory = new FocusMemory();
    outside.focus();
    memory.capture(outside, scope);
    outside.blur();

    expect(memory.restore()).toBe(false);
  });
});
