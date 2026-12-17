import { FlintHook } from "../lib/core";

type StepKind = "normal" | "large" | "small";
type CurrencyDisplay = "symbol" | "code" | "name" | "narrowSymbol";

const HOLD_DELAY = 500;
const HOLD_INTERVAL = 80;
const DEFAULT_STEP = 1;

/**
 * Keeps a number input's steppers, bounds, keyboard stepping, and ARIA value in
 * step. The server renders the initial value and bounds; the hook owns editing
 * and dispatches `input`/`change` so LiveView sees programmatic changes.
 */
export class NumberInput extends FlintHook {
  private controller: AbortController | null = null;
  private holdTimeout: number | null = null;
  private holdInterval: number | null = null;
  private formatterKey = "";
  private cachedFormatter: Intl.NumberFormat | null = null;
  private claimedName: string | null = null;

  private get control(): HTMLInputElement | null {
    return this.parts.control instanceof HTMLInputElement ? this.parts.control : null;
  }

  private get rawControl(): HTMLInputElement | null {
    return this.parts.raw instanceof HTMLInputElement ? this.parts.raw : null;
  }

  private get format(): string | null {
    return this.el.getAttribute("data-format");
  }

  private get currency(): string | null {
    return this.el.getAttribute("data-currency");
  }

  private get currencyDisplay(): string | null {
    return this.el.getAttribute("data-currency-display");
  }

  private get locale(): string {
    return this.el.getAttribute("data-locale") || "en";
  }

  private get useGrouping(): boolean {
    return this.el.getAttribute("data-use-grouping") !== "false";
  }

  private get formatting(): boolean {
    return this.format !== null && this.rawControl !== null;
  }

  private get disabled(): boolean {
    return this.el.hasAttribute("data-disabled");
  }

  private get readonly(): boolean {
    return this.el.hasAttribute("data-readonly");
  }

  private get allowNegative(): boolean {
    return this.el.hasAttribute("data-allow-negative");
  }

  private get allowDecimal(): boolean {
    return this.el.hasAttribute("data-allow-decimal");
  }

  private get selectOnFocus(): boolean {
    return this.el.hasAttribute("data-select-on-focus");
  }

  private get min(): number | null {
    return this.numberData("min");
  }

  private get max(): number | null {
    return this.numberData("max");
  }

  private get step(): number {
    const step = this.numberData("step") ?? DEFAULT_STEP;
    return step > 0 ? step : DEFAULT_STEP;
  }

  private get stepText(): string {
    return this.el.getAttribute("data-step") ?? String(DEFAULT_STEP);
  }

  private get largeStep(): number {
    const large = this.numberData("large-step");
    if (large && large > 0) return large;
    return this.round(this.step * 10, this.stepPrecision());
  }

  private get smallStep(): number {
    const small = this.numberData("small-step");
    if (small && small > 0) return small;
    if (!this.allowDecimal) return this.step;

    const derived = this.round(this.step / 10, this.stepPrecision() + 1);
    const digits = this.currencyDigits();
    if (digits !== null) return Math.max(derived, 10 ** -digits);

    return derived;
  }

  mounted(): void {
    super.mounted();

    this.controller = new AbortController();
    const options = { signal: this.controller.signal };

    // Root delegation keeps re-rendered buttons and inputs bound.
    this.el.addEventListener("input", this.handleInput, options);
    this.el.addEventListener("focusin", this.handleFocusIn, options);
    this.el.addEventListener("focusout", this.handleFocusOut, options);
    this.el.addEventListener("keydown", this.handleKeydown, options);
    this.el.addEventListener("pointerdown", this.handlePointerDown, options);
    this.el.addEventListener("pointerout", this.handlePointerOut, options);
    this.el.addEventListener("click", this.handleClick, options);
    window.addEventListener("pointerup", this.handlePointerUp, options);
    window.addEventListener("pointercancel", this.handlePointerUp, options);

    this.activateFormatting();
    this.sync();
  }

  updated(): void {
    this.refreshParts();
    this.stopHold();
    this.activateFormatting();
    this.sync();
  }

  destroyed(): void {
    this.stopHold();
    this.controller?.abort();
    this.controller = null;

    const control = this.control;
    const raw = this.rawControl;
    const name = this.claimedName ?? (raw ? raw.getAttribute("name") : null);

    if (control && name !== null) {
      if (raw) {
        control.value = raw.value;
        raw.removeAttribute("name");
      }

      control.setAttribute("name", name);
      this.claimedName = null;
    }
  }

  private numberData(name: string): number | null {
    const raw = this.el.getAttribute(`data-${name}`);
    if (raw === null || raw.trim() === "") return null;

    const value = Number(raw);
    return Number.isFinite(value) ? value : null;
  }

  private activateFormatting(): void {
    if (!this.formatting) {
      this.releaseFormatting();
      return;
    }

    const control = this.control;
    const raw = this.rawControl;
    if (!control || !raw) return;

    this.claimName();

    if (document.activeElement === control && !this.readonly) {
      this.renderEditable();
    } else {
      this.renderFormatted();
    }
  }

  private claimName(): void {
    const control = this.control;
    const raw = this.rawControl;
    if (!control || !raw) return;

    const name = control.getAttribute("name");
    if (name !== null) {
      this.claimedName = name;
      raw.setAttribute("name", name);
      control.removeAttribute("name");
    }

    const form = control.getAttribute("form");
    if (form === null) {
      raw.removeAttribute("form");
    } else {
      raw.setAttribute("form", form);
    }
  }

  private releaseFormatting(): void {
    const control = this.control;
    if (!control || this.claimedName === null) return;

    if (!control.hasAttribute("name")) {
      control.setAttribute("name", this.claimedName);
    }

    this.claimedName = null;
  }

  private renderFormatted(): void {
    const control = this.control;
    const raw = this.rawControl;
    if (!control || !raw) return;

    control.value = raw.value === "" ? "" : this.formatRaw(raw.value);
  }

  private renderEditable(): void {
    const control = this.control;
    const raw = this.rawControl;
    if (!control || !raw) return;

    control.value = this.editableValue(raw.value);
  }

  private renderControlDisplay(): void {
    if (document.activeElement === this.control && !this.readonly) {
      this.renderEditable();
    } else {
      this.renderFormatted();
    }
  }

  private editableValue(raw: string): string {
    if (!this.formatting || raw === "") return raw;
    return raw.replace(".", this.decimalSeparator());
  }

  private rawValue(): string {
    if (this.formatting) return this.rawControl!.value;
    return this.control?.value ?? "";
  }

  private formatRaw(value: string): string {
    const parsed = this.parse(value);
    if (parsed === null) return value;

    const formatter = this.numberFormatter();
    if (!formatter) return value;

    try {
      return formatter.format(parsed);
    } catch {
      return value;
    }
  }

  private numberFormatter(): Intl.NumberFormat | null {
    const format = this.format;
    if (!format) return null;

    const key = [
      format,
      this.currency ?? "",
      this.currencyDisplay ?? "",
      this.locale,
      String(this.useGrouping),
    ].join("|");

    if (key === this.formatterKey) return this.cachedFormatter;
    this.formatterKey = key;

    const options: Intl.NumberFormatOptions = {
      style: format === "currency" || format === "percent" ? format : "decimal",
      useGrouping: this.useGrouping,
    };

    if (this.currency) options.currency = this.currency;

    const display = this.currencyDisplay;
    if (display) {
      options.currencyDisplay =
        display === "narrow_symbol" ? "narrowSymbol" : (display as CurrencyDisplay);
    }

    try {
      this.cachedFormatter = new Intl.NumberFormat(this.locale, options);
    } catch {
      this.cachedFormatter = null;
    }

    return this.cachedFormatter;
  }

  private decimalSeparator(): string {
    try {
      const formatter = new Intl.NumberFormat(this.locale);
      const decimal = formatter.formatToParts(1.1).find((part) => part.type === "decimal");
      return decimal?.value ?? ".";
    } catch {
      return ".";
    }
  }

  private currencyDigits(): number | null {
    if (this.format !== "currency") return null;

    const formatter = this.numberFormatter();
    if (!formatter) return null;

    return formatter.resolvedOptions().maximumFractionDigits ?? null;
  }

  private sanitizeFormatted(value: string): { editable: string; raw: string } {
    const decimal = this.decimalSeparator();
    let editable = "";
    let raw = "";
    let hasMinus = false;
    let hasDecimal = false;

    for (const char of value) {
      if (char >= "0" && char <= "9") {
        editable += char;
        raw += char;
      } else if (char === "-" && this.allowNegative && !hasMinus && raw === "") {
        editable += char;
        raw += char;
        hasMinus = true;
      } else if (char === decimal && this.allowDecimal && !hasDecimal) {
        editable += char;
        raw += ".";
        hasDecimal = true;
      }
    }

    return { editable, raw };
  }

  private valueCharCount(value: string, end: number): number {
    const decimal = this.decimalSeparator();
    let count = 0;

    for (const char of Array.from(value.slice(0, end))) {
      if ((char >= "0" && char <= "9") || char === "-" || char === decimal) {
        count += 1;
      }
    }

    return count;
  }

  private caretAfterValueChars(value: string, count: number): number {
    if (count <= 0) return 0;

    const decimal = this.decimalSeparator();
    let seen = 0;
    let index = 0;

    for (const char of Array.from(value)) {
      if ((char >= "0" && char <= "9") || char === "-" || char === decimal) {
        seen += 1;
      }

      index += char.length;
      if (seen >= count) break;
    }

    return index;
  }

  private decimalPlaces(value: string): number {
    const normalized = value.trim().toLowerCase();
    const [mantissa = "", exponent] = normalized.split("e");
    const fraction = mantissa.split(".")[1]?.length ?? 0;
    return Math.max(0, fraction - Number(exponent ?? 0));
  }

  private stepPrecision(): number {
    return this.allowDecimal ? this.decimalPlaces(this.stepText) : 0;
  }

  private precisionFor(step: number): number {
    return Math.max(this.stepPrecision(), this.decimalPlaces(String(step)));
  }

  // The finest configured step sets the precision a rounded value keeps, so a
  // small step is not rounded away when the field loses focus.
  private valuePrecision(): number {
    if (!this.allowDecimal) return 0;

    const digits = this.currencyDigits();
    if (digits !== null) return digits;

    return Math.max(
      this.stepPrecision(),
      this.decimalPlaces(String(this.largeStep)),
      this.decimalPlaces(String(this.smallStep)),
    );
  }

  private round(value: number, precision: number): number {
    const factor = 10 ** precision;
    return Math.round((value + Number.EPSILON) * factor) / factor;
  }

  private clamp(value: number): number {
    const min = this.min;
    const max = this.max;
    let next = value;
    if (min !== null) next = Math.max(min, next);
    if (max !== null) next = Math.min(max, next);
    return next;
  }

  private parse(value: string): number | null {
    const trimmed = value.trim();
    if (trimmed === "" || trimmed === "-" || trimmed === "." || trimmed === "-.") return null;

    const parsed = Number(trimmed);
    return Number.isFinite(parsed) ? parsed : null;
  }

  private numberString(value: number): string {
    if (Object.is(value, -0)) return "0";
    return String(value);
  }

  private startValue(): number {
    const min = this.min;
    const start = min ?? 0;
    return this.clamp(this.allowNegative ? start : Math.max(0, start));
  }

  private sanitize(value: string): string {
    let result = "";
    let hasMinus = false;
    let hasDot = false;

    for (const char of value) {
      if (char >= "0" && char <= "9") {
        result += char;
      } else if (char === "-" && this.allowNegative && !hasMinus && result === "") {
        result += "-";
        hasMinus = true;
      } else if (char === "." && this.allowDecimal && !hasDot) {
        result += ".";
        hasDot = true;
      }
    }

    return result;
  }

  private setValue(value: string, dispatchChange: boolean): void {
    const control = this.control;
    if (!control) return;

    if (this.formatting) {
      const raw = this.rawControl!;

      if (raw.value !== value) {
        raw.value = value;
        this.renderControlDisplay();
        control.dispatchEvent(new Event("input", { bubbles: true, composed: true }));
        if (dispatchChange) {
          control.dispatchEvent(new Event("change", { bubbles: true, composed: true }));
        }
      } else {
        this.renderControlDisplay();
      }

      this.sync();
      return;
    }

    if (control.value !== value) {
      control.value = value;
      control.dispatchEvent(new Event("input", { bubbles: true, composed: true }));
      if (dispatchChange) {
        control.dispatchEvent(new Event("change", { bubbles: true, composed: true }));
      }
    }

    this.sync();
  }

  private stepValue(direction: 1 | -1, kind: StepKind): void {
    if (this.disabled || this.readonly) return;

    const control = this.control;
    if (!control) return;

    const delta = kind === "large" ? this.largeStep : kind === "small" ? this.smallStep : this.step;
    const raw = this.rawValue();
    const current = this.parse(raw);

    if (current === null) {
      this.setValue(this.numberString(this.startValue()), true);
      return;
    }

    // Keep any precision already in the value or the applied step, so a small
    // step followed by a normal step does not drop its fractional part.
    const precision = Math.max(this.precisionFor(delta), this.decimalPlaces(raw));
    const next = this.clamp(this.round(current + direction * delta, precision));
    this.setValue(this.numberString(next), true);
  }

  private normalizeOnBlur(): void {
    const control = this.control;
    if (!control || this.disabled || this.readonly) return;

    const parsed = this.parse(this.rawValue());

    if (parsed === null) {
      this.setValue("", true);
      if (this.formatting) this.renderFormatted();
      return;
    }

    const precision = this.valuePrecision();
    this.setValue(this.numberString(this.clamp(this.round(parsed, precision))), true);
    if (this.formatting) this.renderFormatted();
  }

  private sync(): void {
    if (!this.el.isConnected) return;

    const control = this.control;
    if (!control) return;

    const value = this.rawValue();
    const parsed = this.parse(value);
    const min = this.min;
    const max = this.max;
    const atMin = parsed !== null && min !== null && parsed <= min;
    const atMax = parsed !== null && max !== null && parsed >= max;

    this.el.toggleAttribute("data-empty", value === "");
    this.el.toggleAttribute("data-at-min", atMin);
    this.el.toggleAttribute("data-at-max", atMax);

    if (parsed === null) {
      control.removeAttribute("aria-valuenow");
    } else {
      control.setAttribute("aria-valuenow", String(parsed));
    }

    const prefix = this.el.querySelector<HTMLElement>('[data-part="prefix"]')?.textContent ?? "";
    const suffix = this.el.querySelector<HTMLElement>('[data-part="suffix"]')?.textContent ?? "";

    if (value !== "" && (this.formatting || prefix !== "" || suffix !== "")) {
      const display = this.formatting ? this.formatRaw(value) : value;
      control.setAttribute("aria-valuetext", `${prefix}${display}${suffix}`);
    } else {
      control.removeAttribute("aria-valuetext");
    }

    this.buttons("increment").forEach((button) => {
      button.disabled = this.disabled || this.readonly || atMax;
    });

    this.buttons("decrement").forEach((button) => {
      button.disabled = this.disabled || this.readonly || atMin;
    });
  }

  private buttons(part: "increment" | "decrement"): HTMLButtonElement[] {
    return Array.from(this.el.querySelectorAll<HTMLButtonElement>(`[data-part="${part}"]`));
  }

  private buttonFromEvent(event: Event): HTMLButtonElement | null {
    const target = event.target;
    if (!(target instanceof Element)) return null;

    const button = target.closest<HTMLButtonElement>(
      '[data-part="increment"], [data-part="decrement"]',
    );
    if (!button || !this.el.contains(button)) return null;

    return button;
  }

  private startHold(direction: 1 | -1, kind: StepKind): void {
    this.stopHold();

    this.holdTimeout = window.setTimeout(() => {
      this.holdInterval = window.setInterval(() => {
        this.stepValue(direction, kind);
      }, HOLD_INTERVAL);
    }, HOLD_DELAY);
  }

  private stopHold(): void {
    if (this.holdTimeout !== null) {
      window.clearTimeout(this.holdTimeout);
      this.holdTimeout = null;
    }

    if (this.holdInterval !== null) {
      window.clearInterval(this.holdInterval);
      this.holdInterval = null;
    }
  }

  private handleInput = (event: Event): void => {
    const control = this.control;
    if (!control || event.target !== control) return;

    if (this.formatting) {
      const original = control.value;
      const caret = control.selectionStart ?? original.length;
      const { editable, raw } = this.sanitizeFormatted(original);
      this.rawControl!.value = raw;

      if (editable !== original) {
        control.value = editable;
        const next = this.caretAfterValueChars(editable, this.valueCharCount(original, caret));
        control.setSelectionRange(next, next);
        control.dispatchEvent(new Event("input", { bubbles: true, composed: true }));
      }

      this.sync();
      return;
    }

    const original = control.value;
    const sanitized = this.sanitize(original);

    if (sanitized !== original) {
      const caret = control.selectionStart ?? original.length;
      control.value = sanitized;
      const next = Math.max(0, caret - (original.length - sanitized.length));
      control.setSelectionRange(next, next);
      control.dispatchEvent(new Event("input", { bubbles: true, composed: true }));
    }

    this.sync();
  };

  private handleFocusIn = (event: Event): void => {
    if (event.target !== this.control) return;
    if (this.disabled || this.readonly) return;

    const control = this.control;
    if (!control) return;

    let caret: number | null = null;

    if (this.formatting) {
      const before = control.value;
      const position = control.selectionStart ?? before.length;
      const editable = this.editableValue(this.rawControl!.value);

      if (editable !== before) {
        const count = this.valueCharCount(before, position);
        control.value = editable;
        caret = this.caretAfterValueChars(editable, count);
      }
    }

    if (this.selectOnFocus) {
      window.setTimeout(() => {
        if (document.activeElement === control) control.select();
      }, 0);
    } else if (caret !== null) {
      const next = caret;
      window.setTimeout(() => {
        if (document.activeElement === control) {
          control.setSelectionRange(next, next);
        }
      }, 0);
    }
  };

  private handleFocusOut = (event: Event): void => {
    if (event.target !== this.control) return;
    this.normalizeOnBlur();
  };

  private handleKeydown = (event: KeyboardEvent): void => {
    const control = this.control;
    if (!control || event.target !== control) return;
    if (event.isComposing || event.ctrlKey || event.metaKey) return;
    if (this.disabled || this.readonly) return;

    const kind: StepKind =
      event.altKey && !event.shiftKey ? "small" : event.shiftKey ? "large" : "normal";

    switch (event.key) {
      case "ArrowUp":
      case "ArrowDown": {
        event.preventDefault();
        this.stepValue(event.key === "ArrowUp" ? 1 : -1, kind);
        break;
      }
      case "PageUp":
      case "PageDown": {
        event.preventDefault();
        this.stepValue(event.key === "PageUp" ? 1 : -1, "large");
        break;
      }
      case "Home":
      case "End": {
        if (event.shiftKey || event.altKey) return;

        const bound = event.key === "Home" ? this.min : this.max;
        if (bound === null) return;

        event.preventDefault();
        this.setValue(this.numberString(this.clamp(bound)), true);
        break;
      }
    }
  };

  private handlePointerDown = (event: PointerEvent): void => {
    const button = this.buttonFromEvent(event);
    if (!button || button.disabled || this.disabled || this.readonly) return;
    if (event.button !== 0) return;

    // Keep focus in the input so arrow keys and typing continue to work.
    event.preventDefault();

    const control = this.control;
    if (control && document.activeElement !== control) {
      control.focus({ preventScroll: true });
    }

    const direction = button.dataset.part === "increment" ? 1 : -1;
    const kind: StepKind =
      event.altKey && !event.shiftKey ? "small" : event.shiftKey ? "large" : "normal";

    this.stepValue(direction, kind);
    this.startHold(direction, kind);
  };

  private handlePointerUp = (): void => {
    this.stopHold();
  };

  private handlePointerOut = (event: PointerEvent): void => {
    const button = this.buttonFromEvent(event);
    if (!button) return;

    const related = event.relatedTarget;
    if (related instanceof Node && button.contains(related)) return;

    this.stopHold();
  };

  private handleClick = (event: MouseEvent): void => {
    // Pointer input is handled on `pointerdown`, including hold-to-repeat.
    if (event.detail !== 0) return;

    const button = this.buttonFromEvent(event);
    if (!button || button.disabled || this.disabled || this.readonly) return;

    event.preventDefault();
    const direction = button.dataset.part === "increment" ? 1 : -1;
    const kind: StepKind =
      event.altKey && !event.shiftKey ? "small" : event.shiftKey ? "large" : "normal";
    this.stepValue(direction, kind);
  };
}
