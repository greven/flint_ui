import { FlintHook } from "../lib/core";

/**
 * Keeps a text-like input's clear button in step with the control.
 *
 * The button is server-rendered with `hidden` and an accessible name. The hook
 * reveals it while the control has a value, hides it when the field is empty,
 * disabled, or read-only, and clears the native value on click. Clearing
 * dispatches `input` and `change` through the control so a form-level
 * `phx-change` sees the same event a keystroke would produce.
 */
export class Input extends FlintHook {
  private controller: AbortController | null = null;

  private get control(): HTMLInputElement | null {
    return this.parts.control instanceof HTMLInputElement ? this.parts.control : null;
  }

  private get clearButton(): HTMLButtonElement | null {
    return this.parts.clear instanceof HTMLButtonElement ? this.parts.clear : null;
  }

  private get disabled(): boolean {
    return this.el.hasAttribute("data-disabled");
  }

  private get readonly(): boolean {
    return this.el.hasAttribute("data-readonly");
  }

  mounted(): void {
    super.mounted();

    this.controller = new AbortController();
    const options = { signal: this.controller.signal };

    this.el.addEventListener("click", this.handleClick, options);
    this.el.addEventListener("input", this.handleInput, options);
    this.el.addEventListener("change", this.handleInput, options);

    this.updateClear();
  }

  updated(): void {
    this.refreshParts();
    this.updateClear();
  }

  destroyed(): void {
    this.controller?.abort();
    this.controller = null;
  }

  private updateClear(): void {
    const clear = this.clearButton;
    if (!clear) return;

    const empty = (this.control?.value ?? "") === "";

    clear.toggleAttribute("hidden", empty || this.disabled || this.readonly);
    clear.disabled = this.disabled || this.readonly;
  }

  private clearControl(): void {
    const control = this.control;
    if (!control || this.disabled || this.readonly) return;

    control.value = "";
    control.dispatchEvent(new Event("input", { bubbles: true, composed: true }));
    control.dispatchEvent(new Event("change", { bubbles: true, composed: true }));
    control.focus();
    this.updateClear();
  }

  private handleClick = (event: MouseEvent): void => {
    const target = event.target;
    if (!(target instanceof Element)) return;

    const clear = target.closest('[data-part="clear"]');
    if (!clear || !this.el.contains(clear)) return;

    event.preventDefault();
    this.clearControl();
  };

  // A server patch or a native input can change the value without the hook
  // dispatching anything, so track both events as the source of truth.
  private handleInput = (event: Event): void => {
    if (event.target !== this.control) return;

    this.updateClear();
  };
}
