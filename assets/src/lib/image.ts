type ImageStatus = "loaded" | "error";

let installed = false;

function directPart(root: HTMLElement, name: string): HTMLElement | null {
  for (const child of Array.from(root.children)) {
    if (child.getAttribute("data-part") === name) return child as HTMLElement;
  }
  return null;
}

function imageRoot(image: HTMLImageElement): HTMLElement | null {
  if (image.getAttribute("data-part") !== "image") return null;

  const root = image.closest<HTMLElement>("[data-element]");
  if (!root || root.getAttribute("data-element") !== "image") return null;

  return root;
}

function setState(image: HTMLImageElement, status: ImageStatus): void {
  const root = imageRoot(image);
  if (!root) return;

  const placeholder = directPart(root, "placeholder");
  const fallback = directPart(root, "fallback");
  root.setAttribute("data-status", status);

  if (status === "error") {
    image.hidden = true;
    image.setAttribute("aria-hidden", "true");

    // The placeholder keeps the box reserved, with or without a fallback.
    if (fallback) fallback.hidden = false;
  } else {
    image.hidden = false;
    image.removeAttribute("aria-hidden");

    if (placeholder) placeholder.hidden = true;
    if (fallback) fallback.hidden = true;
  }
}

function handleState(event: Event, status: ImageStatus): void {
  const target = event.target;
  if (!(target instanceof HTMLImageElement)) return;
  setState(target, status);
}

function scanCompleteImages(): void {
  document.querySelectorAll<HTMLImageElement>('img[data-part="image"]').forEach((image) => {
    if (!imageRoot(image)) return;
    if (!image.complete) return;

    setState(image, image.naturalWidth === 0 ? "error" : "loaded");
  });
}

/** Delegated load/error state swaps, so images need no hook or unique DOM id. */
export function installImageState(): void {
  if (installed) return;
  installed = true;

  document.addEventListener("error", (event) => handleState(event, "error"), true);
  document.addEventListener("load", (event) => handleState(event, "loaded"), true);

  scanCompleteImages();
}
