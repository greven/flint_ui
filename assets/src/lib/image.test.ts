import { afterEach, beforeAll, describe, expect, it, vi } from "vitest";
import { installImageState } from "./image";

function setup(opts: { placeholder?: boolean; fallback?: boolean; picture?: boolean } = {}) {
  const { placeholder = false, fallback = false, picture = false } = opts;

  const img = `<img data-part="image" src="https://example.com/photo.jpg" alt="A lake" width="800" height="600" />`;
  document.body.innerHTML = `
    <span data-element="image" data-part="root" data-status="loading">
      ${placeholder ? `<img data-part="placeholder" src="https://example.com/blur.jpg" alt="" aria-hidden="true" />` : ""}
      ${picture ? `<picture><source type="image/avif" srcset="/photo.avif" />${img}</picture>` : img}
      ${fallback ? `<span data-part="fallback" hidden>Image unavailable</span>` : ""}
    </span>
  `;

  return {
    root: document.querySelector<HTMLElement>('[data-element="image"]')!,
    image: document.querySelector<HTMLImageElement>('[data-part="image"]')!,
    placeholder: document.querySelector<HTMLElement>('[data-part="placeholder"]'),
    fallback: document.querySelector<HTMLElement>('[data-part="fallback"]'),
  };
}

beforeAll(() => {
  installImageState();
});

afterEach(() => {
  document.body.innerHTML = "";
});

describe("image state", () => {
  it("marks the image loaded and hides the placeholder on load", () => {
    const { root, image, placeholder } = setup({ placeholder: true });

    image.dispatchEvent(new Event("load"));

    expect(root.getAttribute("data-status")).toBe("loaded");
    expect(image.hidden).toBe(false);
    expect(placeholder!.hidden).toBe(true);
  });

  it("reveals the fallback on error and keeps the placeholder reserving the box", () => {
    const { root, image, placeholder, fallback } = setup({ placeholder: true, fallback: true });

    image.dispatchEvent(new Event("error"));

    expect(root.getAttribute("data-status")).toBe("error");
    expect(image.hidden).toBe(true);
    expect(image.getAttribute("aria-hidden")).toBe("true");
    expect(fallback!.hidden).toBe(false);
    expect(placeholder!.hidden).toBe(false);
  });

  it("keeps the placeholder visible on error when there is no fallback", () => {
    const { root, image, placeholder } = setup({ placeholder: true });

    image.dispatchEvent(new Event("error"));

    expect(root.getAttribute("data-status")).toBe("error");
    expect(image.hidden).toBe(true);
    expect(placeholder!.hidden).toBe(false);
  });

  it("restores the image when a new source loads after an error", () => {
    const { root, image, placeholder, fallback } = setup({ placeholder: true, fallback: true });

    image.dispatchEvent(new Event("error"));
    image.dispatchEvent(new Event("load"));

    expect(root.getAttribute("data-status")).toBe("loaded");
    expect(image.hidden).toBe(false);
    expect(image.getAttribute("aria-hidden")).toBeNull();
    expect(placeholder!.hidden).toBe(true);
    expect(fallback!.hidden).toBe(true);
  });

  it("handles an image wrapped in a picture element", () => {
    const { root, image } = setup({ picture: true });

    image.dispatchEvent(new Event("load"));

    expect(root.getAttribute("data-status")).toBe("loaded");
  });

  it("ignores the placeholder image's own load event", () => {
    const { root, placeholder } = setup({ placeholder: true });

    placeholder!.dispatchEvent(new Event("load"));

    expect(root.getAttribute("data-status")).toBe("loading");
    expect(placeholder!.hidden).toBe(false);
  });

  it("ignores images outside an image root", () => {
    document.body.innerHTML = `<img data-part="image" />`;
    const image = document.querySelector<HTMLImageElement>("img")!;

    image.dispatchEvent(new Event("error"));

    expect(image.hidden).toBe(false);
  });

  it("ignores images that belong to another component", () => {
    document.body.innerHTML = `
      <span data-element="avatar" data-status="loading">
        <img data-part="image" src="https://example.com/avatar.jpg" />
      </span>
    `;
    const image = document.querySelector<HTMLImageElement>("img")!;

    image.dispatchEvent(new Event("error"));

    expect(image.hidden).toBe(false);
    expect(document.querySelector('[data-element="avatar"]')!.getAttribute("data-status")).toBe(
      "loading",
    );
  });
});

describe("image state scan", () => {
  it("marks images that completed before the bundle loaded", async () => {
    vi.resetModules();

    document.body.innerHTML = `
      <span data-element="image" data-part="root" data-status="loading">
        <img data-part="image" src="https://example.com/photo.jpg" alt="A lake" />
      </span>
    `;

    const image = document.querySelector<HTMLImageElement>('[data-part="image"]')!;
    Object.defineProperty(image, "complete", { value: true });
    Object.defineProperty(image, "naturalWidth", { value: 800 });

    const { installImageState: install } = await import("./image");
    install();

    expect(document.querySelector('[data-element="image"]')!.getAttribute("data-status")).toBe(
      "loaded",
    );
  });

  it("marks images that failed before the bundle loaded", async () => {
    vi.resetModules();

    document.body.innerHTML = `
      <span data-element="image" data-part="root" data-status="loading">
        <img data-part="image" src="https://example.com/broken.jpg" alt="A lake" />
        <span data-part="fallback" hidden>Image unavailable</span>
      </span>
    `;

    const image = document.querySelector<HTMLImageElement>('[data-part="image"]')!;
    Object.defineProperty(image, "complete", { value: true });
    Object.defineProperty(image, "naturalWidth", { value: 0 });

    const { installImageState: install } = await import("./image");
    install();

    expect(document.querySelector('[data-element="image"]')!.getAttribute("data-status")).toBe(
      "error",
    );
    expect(document.querySelector<HTMLElement>('[data-part="fallback"]')!.hidden).toBe(false);
  });
});
