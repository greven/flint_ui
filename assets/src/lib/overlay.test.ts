import { afterEach, describe, expect, it } from "vitest";
import { isTopOverlay, registerOverlay, unregisterOverlay } from "./overlay";

const first = document.createElement("div");
const second = document.createElement("div");

afterEach(() => {
  unregisterOverlay(first);
  unregisterOverlay(second);
});

describe("overlay stack", () => {
  it("treats the most recently opened overlay as topmost", () => {
    registerOverlay(first);
    expect(isTopOverlay(first)).toBe(true);

    registerOverlay(second);
    expect(isTopOverlay(second)).toBe(true);
    expect(isTopOverlay(first)).toBe(false);

    unregisterOverlay(second);
    expect(isTopOverlay(first)).toBe(true);
  });

  it("does not duplicate an overlay that registers again", () => {
    registerOverlay(first, false);
    registerOverlay(second, false);
    registerOverlay(first, false);

    // Re-registering updates the entry in place, so order is preserved.
    expect(isTopOverlay(second)).toBe(true);

    unregisterOverlay(second);
    expect(isTopOverlay(first)).toBe(true);
  });

  it("returns false when the stack is empty", () => {
    unregisterOverlay(first);
    expect(isTopOverlay(first)).toBe(false);
  });

  it("keeps a top-layer dialog above a non-modal overlay opened later", () => {
    registerOverlay(first, false);
    registerOverlay(second, true);
    expect(isTopOverlay(second)).toBe(true);
    expect(isTopOverlay(first)).toBe(false);

    unregisterOverlay(second);
    expect(isTopOverlay(first)).toBe(true);
  });
});
