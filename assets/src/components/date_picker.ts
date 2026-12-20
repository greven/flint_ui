import {
  formatDate,
  isDateDisabled,
  type DateFormat,
  type DisabledPattern,
  type Selection,
  type WeekdayFormat,
} from "../lib/calendar";
import { applyMask, deleteDigitAfter, deleteDigitBefore, formatMasked } from "../lib/date-mask";
import { CalendarView, type CalendarViewName } from "../lib/calendar-view";
import { FlintHook, commandError, type CommandContext, type CommandResult } from "../lib/core";
import { LocalStateOverlay } from "../lib/patch";
import { createPositioner, type Align, type Positioner, type Side } from "../lib/position";
import { awaitAnimationsPromise } from "../lib/util";

enum Events {
  Change = "fl:date_picker:change",
}

interface OpenOptions {
  focus?: boolean;
}

interface CloseOptions {
  returnFocus?: boolean;
}

const DEFAULT_OFFSET = 4;
const DEFAULT_PLACEMENT: Side = "bottom";
const DEFAULT_ALIGN: Align = "start";

function readNumber(value: string | undefined, fallback: number): number {
  if (value === undefined || value === "") return fallback;

  const number = Number(value);

  return Number.isFinite(number) ? number : fallback;
}

function readJson<T>(raw: string | undefined, fallback: T): T {
  if (!raw) return fallback;

  try {
    return JSON.parse(raw) as T;
  } catch {
    return fallback;
  }
}

function readValues(raw: string | undefined): string[] {
  const parsed = readJson<unknown>(raw, []);

  return Array.isArray(parsed) ? parsed.map(String).filter((value) => value !== "") : [];
}

function readWeekdayFormat(raw: string | undefined): WeekdayFormat | undefined {
  return raw === "short" || raw === "narrow" || raw === "two_letter" || raw === "long"
    ? raw
    : undefined;
}

function readWeekStart(raw: string | undefined): number | undefined {
  if (raw === undefined || raw === "") return undefined;

  const value = Number(raw);

  return Number.isInteger(value) && value >= 1 && value <= 7 ? value : undefined;
}

function sameValues(left: string[], right: string[]): boolean {
  return left.length === right.length && left.every((value, index) => value === right[index]);
}

/** Client half of the date picker: popup, label, presets, and hidden form inputs. */
export class DatePicker extends FlintHook {
  static component = "date_picker";

  protected commands() {
    return {
      open: (_payload: Record<string, unknown>, _context: CommandContext) =>
        this.openCommand(),
      close: (_payload: Record<string, unknown>, _context: CommandContext) =>
        this.closeCommand(),
      toggle: (_payload: Record<string, unknown>, _context: CommandContext) =>
        this.openState ? this.closeCommand() : this.openCommand(),
    };
  }

  private openCommand(): CommandResult {
    if (this.disabled) return commandError("disabled");
    if (this.readonly) return commandError("readonly");
    this.open({ focus: true });
    return { ok: true, result: { open: this.openState } };
  }

  private closeCommand(): CommandResult {
    this.close({ returnFocus: true });
    return { ok: true, result: { open: this.openState } };
  }

  private selection: Selection = "single";
  private overlay!: LocalStateOverlay<string[]>;

  private get values(): string[] {
    return this.overlay.value;
  }

  private set values(values: string[]) {
    this.overlay.setLocal(values);
  }
  private serverMonth: string | undefined;
  private locale: string | undefined;
  private weekStart: number | undefined;
  private weekdayFormat: WeekdayFormat | undefined;
  private today: string | undefined;
  private min: string | undefined;
  private max: string | undefined;
  private disabledDates: DisabledPattern[] = [];
  private hideOutsideDays = false;
  private numberOfMonths = 1;
  private weekNumbers = false;
  private defaultView: CalendarViewName = "day";
  private typeable = false;
  private inputFormat = "yyyy-mm-dd";
  private format: DateFormat = "medium";
  private rangeSeparator = " – ";
  private countLabel = "%{count} dates";
  private placeholder = "";
  private closeOnSelect = true;
  private disabled = false;
  private readonly = false;
  private name = "";
  private endName = "";
  private formId: string | undefined;
  private placement: Side = DEFAULT_PLACEMENT;
  private align: Align = DEFAULT_ALIGN;
  private offset = DEFAULT_OFFSET;
  private onChange = "";

  private openState = false;
  private calendar: CalendarView | null = null;
  private calendarMount: HTMLElement | null = null;
  private calendarSignature = "";
  private positioner: Positioner | null = null;
  private controller: AbortController | null = null;
  private form: HTMLFormElement | null = null;

  private get trigger(): HTMLButtonElement | HTMLInputElement | null {
    return this.parts.trigger instanceof HTMLButtonElement ||
      this.parts.trigger instanceof HTMLInputElement
      ? this.parts.trigger
      : null;
  }

  private get indicator(): HTMLButtonElement | null {
    return this.parts.indicator instanceof HTMLButtonElement ? this.parts.indicator : null;
  }

  private get textInput(): HTMLInputElement | null {
    return this.typeable && this.parts.trigger instanceof HTMLInputElement
      ? this.parts.trigger
      : null;
  }

  private get valueElement(): HTMLElement | null {
    return this.parts.value ?? null;
  }

  private get clearButton(): HTMLButtonElement | null {
    return this.parts.clear instanceof HTMLButtonElement ? this.parts.clear : null;
  }

  private get content(): HTMLElement | null {
    return this.parts.content ?? null;
  }

  private get inputs(): HTMLElement | null {
    return this.parts.inputs ?? null;
  }

  private get presets(): HTMLElement | null {
    return this.parts.presets ?? null;
  }

  mounted(): void {
    super.mounted();

    this.controller = new AbortController();
    const options = { signal: this.controller.signal };

    this.el.addEventListener("click", this.handleClick, options);
    this.el.addEventListener("input", this.handleInput, options);
    this.el.addEventListener("keydown", this.handleKeydown, options);

    document.addEventListener("pointerdown", this.handleOutsidePointerDown, {
      signal: this.controller.signal,
      capture: true,
    });

    this.readConfig();
    this.overlay = new LocalStateOverlay(() => readValues(this.el.dataset.values), { equals: sameValues });
    this.serverMonth = this.el.dataset.month || undefined;
    this.bindForm();
    this.mountCalendar();
    this.setState(false);
    this.renderChrome(false);
  }

  updated(): void {
    super.updated();

    const previousMount = this.calendarMount;
    const previousSignature = this.calendarSignature;
    const previousMonth = this.serverMonth;
    const wasOpen = this.openState;
    const hadCalendarFocus = this.calendarMount?.contains(document.activeElement) ?? false;

    this.readConfig();
    this.bindForm();

    const mount = this.parts.calendar ?? null;
    let remounted = false;

    if (
      mount !== previousMount ||
      this.calendarSignature !== previousSignature ||
      !mount ||
      !this.calendar ||
      !this.calendar.getViewElement().isConnected
    ) {
      const month = this.calendar?.getMonth();
      const view = this.calendar?.getView();
      this.calendar?.destroy();
      this.calendar = null;
      this.calendarMount = mount;
      this.mountCalendar(month, view);
      remounted = true;
    }

    const { serverChanged } = this.overlay.sync();

    if (serverChanged) {
      this.calendar?.setValues(this.values);
      this.renderChrome(true);
    }

    const month = this.el.dataset.month || undefined;

    if (month && month !== previousMonth) {
      this.calendar?.setMonth(month);
    }

    if (this.disabled && wasOpen) {
      this.close({ returnFocus: false });
      return;
    }

    this.setState(wasOpen);
    if (this.calendar && this.calendarMount) {
      this.calendarMount.dataset.view = this.calendar.getView();
    }

    if (wasOpen && this.content) {
      this.content.setAttribute("data-state", "open");

      try {
        this.content.showPopover?.();
      } catch {
        // Already open.
      }

      this.positioner?.restore();
      this.position();
      if (remounted || hadCalendarFocus) this.calendar?.focus();
    } else if (this.content) {
      // A LiveView patch drops hook-owned inline styles; keep the leaving popup anchored.
      this.positioner?.restore();
    }

    this.renderChrome(false);
  }

  destroyed(): void {
    super.destroyed();
    this.positioner?.stop();
    this.positioner = null;
    this.calendar?.destroy();
    this.calendar = null;
    this.controller?.abort();
    this.controller = null;

    if (this.form) {
      this.form.removeEventListener("reset", this.handleFormReset);
      this.form = null;
    }

    try {
      this.content?.hidePopover?.();
    } catch {
      // Already hidden or detached.
    }
  }

  private readConfig(): void {
    this.selection = (this.el.dataset.selection as Selection | undefined) ?? "single";
    this.locale = this.el.dataset.locale || document.documentElement.lang || undefined;
    this.weekStart = readWeekStart(this.el.dataset.weekStart);
    this.weekdayFormat = readWeekdayFormat(this.el.dataset.weekdayFormat);
    this.today = this.el.dataset.today || undefined;
    this.min = this.el.dataset.min || undefined;
    this.max = this.el.dataset.max || undefined;
    this.disabledDates = readJson<DisabledPattern[]>(this.el.dataset.disabledDates, []);
    this.hideOutsideDays = this.el.hasAttribute("data-hide-outside-days");
    this.numberOfMonths = readNumber(this.el.dataset.numberOfMonths, 1);
    this.weekNumbers = this.el.hasAttribute("data-week-numbers");
    this.typeable = this.el.hasAttribute("data-typeable");
    this.inputFormat = this.el.dataset.inputFormat || "yyyy-mm-dd";
    this.defaultView = (this.el.dataset.defaultView as CalendarViewName | undefined) ?? "day";
    this.format = (this.el.dataset.format as DateFormat | undefined) ?? "medium";
    this.rangeSeparator = this.el.dataset.rangeSeparator || " – ";
    this.countLabel = this.el.dataset.countLabel || "%{count} dates";
    this.placeholder = this.el.dataset.placeholder || "";
    this.closeOnSelect = this.el.dataset.closeOnSelect !== "false";
    this.disabled = this.el.hasAttribute("data-disabled");
    this.readonly = this.el.hasAttribute("data-readonly");
    this.name = this.el.dataset.name || "";
    this.endName = this.el.dataset.endName || "";
    this.formId = this.el.dataset.form || undefined;
    this.placement = (this.el.dataset.placement as Side | undefined) ?? DEFAULT_PLACEMENT;
    this.align = (this.el.dataset.align as Align | undefined) ?? DEFAULT_ALIGN;
    this.offset = readNumber(this.el.dataset.offset, DEFAULT_OFFSET);
    this.onChange = this.el.dataset.onChange || "";
    this.serverMonth = this.el.dataset.month || undefined;

    this.calendarSignature = JSON.stringify({
      selection: this.selection,
      locale: this.locale,
      weekStart: this.weekStart,
      weekdayFormat: this.weekdayFormat,
      today: this.today,
      min: this.min,
      max: this.max,
      disabled: this.disabledDates,
      hideOutsideDays: this.hideOutsideDays,
      numberOfMonths: this.numberOfMonths,
      weekNumbers: this.weekNumbers,
      defaultView: this.defaultView,
      days: this.readDaySignature(),
    });
  }

  private readDaySignature(): string {
    return Array.from(this.el.querySelectorAll<HTMLTemplateElement>("template[data-day-content]"))
      .map((template) => `${template.dataset.date}:${template.innerHTML}`)
      .join("|");
  }

  private mountCalendar(month?: string, view?: CalendarViewName): void {
    const mount = this.parts.calendar ?? null;
    if (!(mount instanceof HTMLElement)) return;

    this.calendarMount = mount;
    this.calendar = new CalendarView(mount, {
      selection: this.selection,
      values: [...this.values],
      month: month ?? this.serverMonth,
      locale: this.locale,
      weekStart: this.weekStart,
      weekdayFormat: this.weekdayFormat,
      today: this.today,
      min: this.min,
      max: this.max,
      disabled: this.disabledDates,
      hideOutsideDays: this.hideOutsideDays,
      numberOfMonths: this.numberOfMonths,
      weekNumbers: this.weekNumbers,
      dayContentRoot: this.el,
      view: view ?? this.defaultView,
      onSelect: (values) => this.handleCalendarSelect(values),
    });
  }

  private handleCalendarSelect(values: string[]): void {
    this.values = [...values];
    this.renderChrome(true);

    const complete = this.selection !== "range" || values.length === 0 || values.length === 2;

    if (!complete) {
      this.syncInputs(false);
      return;
    }

    this.syncInputs(true);
    this.emitChange();

    if (this.closeOnSelect && this.selection !== "multiple" && values.length > 0) {
      this.close({ returnFocus: true });
    }
  }

  private label(): string {
    if (this.values.length === 0) return this.placeholder;

    if (this.selection === "multiple") {
      return this.countLabel.replace("%{count}", String(this.values.length));
    }

    if (this.selection === "range") {
      return this.values
        .map((value) => formatDate(value, this.locale, this.format))
        .join(this.rangeSeparator);
    }

    return formatDate(this.values[0]!, this.locale, this.format);
  }

  private inputValue(): string {
    if (this.values.length === 0) return "";
    if (this.selection !== "single") return this.label();

    return formatMasked(this.values[0]!, this.inputFormat);
  }

  private renderChrome(updateLabel: boolean): void {
    const empty = this.values.length === 0;

    if (updateLabel) {
      const input = this.textInput;
      const value = this.valueElement;

      if (input) {
        input.value = this.inputValue();
        this.el.removeAttribute("data-input-invalid");
      } else if (value) {
        value.textContent = this.label();
      }
    }

    this.valueElement?.toggleAttribute("data-placeholder", empty);
    this.el.toggleAttribute("data-filled", !empty);

    const clear = this.clearButton;
    if (clear) clear.hidden = empty || this.disabled;

    this.renderPresets();
  }

  private renderPresets(): void {
    const presets = this.presets;
    if (!presets) return;

    for (const button of presets.querySelectorAll<HTMLElement>('[data-part="preset"]')) {
      const values = readValues(button.dataset.values);
      button.toggleAttribute("data-active", sameValues(values, this.values));
    }
  }

  private syncInputs(dispatch: boolean): void {
    const container = this.inputs;
    if (!container) return;

    const inputs: HTMLInputElement[] = [];

    if (this.selection === "range") {
      const complete = this.values.length === 2;
      inputs.push(this.createInput(complete ? this.values[0]! : "", this.name, "start"));
      inputs.push(this.createInput(complete ? this.values[1]! : "", this.endName, "end"));
    } else if (this.selection === "multiple") {
      if (this.values.length === 0) {
        inputs.push(this.createInput("", this.name));
      } else {
        for (const value of this.values) inputs.push(this.createInput(value, this.name));
      }
    } else {
      inputs.push(this.createInput(this.values[0] ?? "", this.name));
    }

    container.replaceChildren(...inputs);

    if (!dispatch) return;

    const signal = inputs[0];
    if (!signal) return;

    signal.dispatchEvent(new Event("input", { bubbles: true }));
    signal.dispatchEvent(new Event("change", { bubbles: true }));
  }

  private createInput(value: string, name: string, role?: string): HTMLInputElement {
    const input = document.createElement("input");
    input.type = "hidden";
    input.setAttribute("data-part", "input");
    if (role) input.dataset.role = role;
    if (name) input.name = name;
    input.value = value;
    if (this.formId) input.setAttribute("form", this.formId);
    input.disabled = this.disabled;

    return input;
  }

  private emitChange(): void {
    const detail = {
      id: this.el.id,
      selection: this.selection,
      values: [...this.values],
    };

    this.el.dispatchEvent(new CustomEvent(Events.Change, { bubbles: true, detail }));

    if (this.onChange) this.pushEvent(this.onChange, detail);
  }

  private clear(): void {
    if (this.disabled || this.readonly || this.values.length === 0) return;

    this.values = [];
    this.calendar?.setValues([]);
    this.renderChrome(true);
    this.syncInputs(true);
    this.emitChange();

    if (this.openState) this.calendar?.focus();
    else this.trigger?.focus();
  }

  private applyPreset(button: HTMLElement): void {
    const values = readValues(button.dataset.values);
    if (values.length === 0) return;
    if (this.selection === "range" && values.length !== 2) return;

    this.values = values;
    this.calendar?.setValues(values);
    this.renderChrome(true);
    this.syncInputs(true);
    this.emitChange();

    if (this.closeOnSelect && this.selection !== "multiple") {
      this.close({ returnFocus: true });
    }
  }

  private bindForm(): void {
    const form = this.el.closest("form");

    if (form === this.form) return;

    if (this.form) this.form.removeEventListener("reset", this.handleFormReset);

    this.form = form;

    if (this.form) this.form.addEventListener("reset", this.handleFormReset);
  }

  private position(): void {
    const content = this.content;
    const reference = this.parts.control ?? this.trigger;
    if (!content || !reference) return;

    this.positioner?.stop();
    this.positioner = createPositioner(reference, content, {
      placement: this.placement,
      align: this.align,
      offset: this.offset,
    });

    void this.positioner.start().catch(() => {});
  }

  private open(options: OpenOptions = {}): void {
    if (this.openState || this.disabled || this.readonly) return;

    const content = this.content;
    if (!content) return;

    this.setState(true);
    content.setAttribute("data-state", "closed");

    try {
      content.showPopover?.();
    } catch {
      // The content may already be open after a patch.
    }

    const reveal = (): void => {
      if (!this.openState) return;

      content.setAttribute("data-state", "open");

      if (options.focus !== false) this.calendar?.focus();
    };

    this.position();
    requestAnimationFrame(reveal);
  }

  private close(options: CloseOptions = {}): void {
    if (!this.openState) return;

    this.openState = false;
    this.positioner?.stop();
    this.setState(false);

    const content = this.content;
    content?.setAttribute("data-state", "closed");

    if (options.returnFocus) this.trigger?.focus();

    if (content) {
      awaitAnimationsPromise(content).then(() => {
        if (this.openState) return;

        try {
          content.hidePopover?.();
        } catch {
          // Already hidden or detached.
        }
      });
    }
  }

  private setState(open: boolean): void {
    this.openState = open;
    this.el.setAttribute("data-state", open ? "open" : "closed");

    if (this.trigger && !(this.trigger instanceof HTMLInputElement)) {
      this.trigger.setAttribute("aria-expanded", open ? "true" : "false");
    }

    this.indicator?.setAttribute("aria-expanded", open ? "true" : "false");
  }

  private handleClick = (event: MouseEvent): void => {
    if (this.disabled) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const clear = target.closest('[data-part="clear"]');
    if (clear) {
      event.preventDefault();
      this.clear();
      return;
    }

    if (this.typeable) {
      const indicator = target.closest('[data-part="indicator"]');

      if (indicator) {
        event.preventDefault();
        if (this.readonly) return;

        if (this.openState) this.close({ returnFocus: true });
        else this.open({ focus: true });

        return;
      }
    }

    const preset = target.closest<HTMLElement>('[data-part="preset"]');
    if (preset) {
      event.preventDefault();
      this.applyPreset(preset);
      return;
    }

    const trigger = target.closest('[data-part="trigger"]');
    if (trigger) {
      if (this.readonly || this.typeable) return;

      event.preventDefault();

      if (this.openState) this.close({ returnFocus: true });
      else this.open({ focus: true });

      return;
    }

    if (this.readonly || this.typeable || this.openState) return;

    const control = target.closest('[data-part="control"]');
    if (control) this.open({ focus: true });
  };

  private handleInput = (event: Event): void => {
    const input = this.textInput;
    if (!input || event.target !== input) return;

    this.syncTypedValue(input);
  };

  private syncTypedValue(
    input: HTMLInputElement,
    raw = input.value,
    rawCaret = input.selectionStart ?? undefined,
  ): void {
    const result = applyMask(raw, this.inputFormat, rawCaret);
    input.value = result.value;

    try {
      input.setSelectionRange(result.caret, result.caret);
    } catch {
      // Some input types do not expose a selection.
    }

    if (result.complete && result.iso) {
      if (isDateDisabled(result.iso, this.disabledDates, this.min, this.max)) {
        this.el.setAttribute("data-input-invalid", "");
        this.clearValuesForInvalidInput();
        return;
      }

      this.el.removeAttribute("data-input-invalid");

      if (!sameValues(this.values, [result.iso])) {
        this.values = [result.iso];
        this.calendar?.setValues(this.values);
        this.renderChrome(false);
        this.syncInputs(true);
        this.emitChange();
      }

      return;
    }

    this.el.removeAttribute("data-input-invalid");
    if (result.complete) this.el.setAttribute("data-input-invalid", "");

    if (this.values.length > 0 && (result.value === "" || !result.complete || !result.iso)) {
      this.values = [];
      this.calendar?.setValues([]);
      this.renderChrome(false);
      this.syncInputs(true);
      this.emitChange();
    }
  }

  private clearValuesForInvalidInput(): void {
    if (this.values.length === 0) return;

    this.values = [];
    this.calendar?.setValues([]);
    this.renderChrome(false);
    this.syncInputs(true);
    this.emitChange();
  }

  private handleKeydown = (event: KeyboardEvent): void => {
    if (event.key === "Escape" && this.openState) {
      event.preventDefault();
      this.close({ returnFocus: true });
      return;
    }

    if (this.handleMaskedKeydown(event)) return;

    if (event.key !== "Tab" || !this.openState) return;

    const focusable = this.focusable();
    if (focusable.length === 0) return;

    const first = focusable[0]!;
    const last = focusable[focusable.length - 1]!;
    const active = document.activeElement;

    if (event.shiftKey && active === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && active === last) {
      event.preventDefault();
      first.focus();
    }
  };

  private handleMaskedKeydown(event: KeyboardEvent): boolean {
    const input = this.textInput;
    if (!input || event.target !== input) return false;

    const start = input.selectionStart ?? 0;
    const end = input.selectionEnd ?? 0;
    if (start !== end) return false;

    if (event.key === "Backspace" && start > 0) {
      const previous = input.value[start - 1] ?? "";

      if (start === input.value.length || !/\d/.test(previous)) {
        event.preventDefault();
        const next = deleteDigitBefore(input.value, start);
        this.syncTypedValue(input, next.value, next.caret);
        return true;
      }
    }

    if (event.key === "Delete") {
      const next = input.value[start] ?? "";

      if (!/\d/.test(next)) {
        event.preventDefault();
        const result = deleteDigitAfter(input.value, start);
        this.syncTypedValue(input, result.value, result.caret);
        return true;
      }
    }

    return false;
  }

  private focusable(): HTMLElement[] {
    const content = this.content;
    if (!content) return [];

    return Array.from(
      content.querySelectorAll<HTMLElement>(
        'button:not([disabled]):not([aria-disabled="true"]), [href], input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])',
      ),
    ).filter((element) => !element.hidden && element.tabIndex !== -1);
  }

  private handleOutsidePointerDown = (event: PointerEvent): void => {
    if (!this.openState) return;

    const target = event.target;
    if (!(target instanceof Node)) return;
    if (this.el.contains(target)) return;

    this.deferOutsideDismiss(() => this.close({ returnFocus: false }), true);
  };

  private handleFormReset = (): void => {
    queueMicrotask(() => {
      if (this.openState) this.close({ returnFocus: false });

      this.overlay.clearLocal();
      this.calendar?.setValues(this.values);
      this.renderChrome(true);
      this.syncInputs(false);
    });
  };
}
