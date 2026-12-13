/** Delegated `[data-copy]` behavior installed once by the core bundle; state is client-only for `data-copy-duration` ms. */

const TRIGGER = "[data-copy]";
const STATUS_ID = "flint-copy-status";
const DEFAULT_DURATION = 2000;
const DEFAULT_SUCCESS_LABEL = "Copied";
const DEFAULT_ERROR_LABEL = "Copy failed";

const timers = new WeakMap<Element, ReturnType<typeof setTimeout>>();
let installed = false;

interface CopySource {
  value: string | undefined;
  from: string | undefined;
  attribute: string | undefined;
  property: string | undefined;
  duration: number;
  successLabel: string;
  errorLabel: string;
}

function sourceFor(el: HTMLElement): CopySource {
  const duration = Number.parseInt(el.dataset.copyDuration ?? "", 10);

  return {
    value: el.dataset.copyValue,
    from: el.dataset.copyFrom,
    attribute: el.dataset.copyAttribute,
    property: el.dataset.copyProperty,
    duration: Number.isFinite(duration) && duration >= 0 ? duration : DEFAULT_DURATION,
    successLabel: el.dataset.copySuccessLabel || DEFAULT_SUCCESS_LABEL,
    errorLabel: el.dataset.copyErrorLabel || DEFAULT_ERROR_LABEL,
  };
}

/** `from` beats `value`, `property` beats `attribute`; missing resolves to empty string. */
function resolveText(source: CopySource): string {
  if (!source.from) return source.value ?? "";

  const target = document.getElementById(source.from);
  if (!target) return "";

  if (source.property) {
    const value = (target as unknown as Record<string, unknown>)[source.property];
    return value === null || value === undefined ? "" : String(value);
  }

  if (source.attribute) return target.getAttribute(source.attribute) ?? "";

  return target.textContent ?? "";
}

function fallbackCopy(text: string): boolean {
  if (typeof document.execCommand !== "function") return false;

  const active = document.activeElement;
  const textarea = document.createElement("textarea");
  textarea.value = text;
  textarea.setAttribute("readonly", "");
  textarea.style.position = "fixed";
  textarea.style.top = "-9999px";
  textarea.style.opacity = "0";
  document.body.appendChild(textarea);
  textarea.select();

  let copied = false;

  try {
    copied = document.execCommand("copy");
  } catch {
    copied = false;
  }

  textarea.remove();
  if (active instanceof HTMLElement) active.focus();

  return copied;
}

async function writeText(text: string): Promise<void> {
  if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
    try {
      await navigator.clipboard.writeText(text);
      return;
    } catch (error) {
      if (fallbackCopy(text)) return;
      throw error;
    }
  }

  if (fallbackCopy(text)) return;
  throw new Error("Clipboard is unavailable");
}

function statusRegion(): HTMLElement | null {
  if (!document.body) return null;

  const existing = document.getElementById(STATUS_ID);
  if (existing) return existing;

  const region = document.createElement("div");
  region.id = STATUS_ID;
  region.setAttribute("role", "status");
  region.setAttribute("aria-live", "polite");
  region.setAttribute("aria-atomic", "true");
  region.style.cssText =
    "position:fixed;width:1px;height:1px;padding:0;margin:-1px;overflow:hidden;clip:rect(0 0 0 0);clip-path:inset(50%);white-space:nowrap;border:0;";
  document.body.appendChild(region);

  return region;
}

/** Clearing first then writing on the next microtask re-announces a repeated message. */
function announce(message: string): void {
  const region = statusRegion();
  if (!region) return;

  region.textContent = "";
  queueMicrotask(() => {
    region.textContent = message;
  });
}

function clearTimer(el: Element): void {
  const timer = timers.get(el);
  if (timer === undefined) return;

  clearTimeout(timer);
  timers.delete(el);
}

function setState(el: HTMLElement, state: "success" | "error", source: CopySource): void {
  clearTimer(el);
  el.setAttribute("data-state", state);
  announce(state === "success" ? source.successLabel : source.errorLabel);

  const timer = setTimeout(() => {
    el.removeAttribute("data-state");
    timers.delete(el);
  }, source.duration);

  timers.set(el, timer);
}

function triggerFor(target: EventTarget | null): HTMLElement | null {
  if (!(target instanceof Element)) return null;

  const trigger = target.closest<HTMLElement>(TRIGGER);
  if (!trigger) return null;

  return trigger;
}

function isDisabled(el: HTMLElement): boolean {
  if (el.hasAttribute("data-disabled")) return true;
  if (el.getAttribute("aria-disabled") === "true") return true;

  return (el instanceof HTMLButtonElement || el instanceof HTMLInputElement) && el.disabled;
}

async function copy(el: HTMLElement, source: CopySource): Promise<void> {
  clearTimer(el);

  try {
    const text = resolveText(source);
    if (text === "") throw new Error("Nothing to copy");

    await writeText(text);
    setState(el, "success", source);
  } catch {
    setState(el, "error", source);
  }
}

function handleClick(event: MouseEvent): void {
  const el = triggerFor(event.target);
  if (!el || isDisabled(el)) return;

  void copy(el, sourceFor(el));
}

/** Installs delegated copy; idempotent across bundle entries. */
export function installCopy(): void {
  if (installed || typeof document === "undefined") return;
  installed = true;

  statusRegion();
  document.addEventListener("click", handleClick);
}
