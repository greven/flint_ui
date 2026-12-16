import { CalendarView, type CalendarViewName } from "../lib/calendar-view";
import type { DisabledPattern, Selection, WeekdayFormat } from "../lib/calendar";
import { FlintHook } from "../lib/core";

const EVENT_CHANGE = "fl:calendar:change";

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

function sameValues(left: string[], right: string[]): boolean {
  return left.length === right.length && left.every((value, index) => value === right[index]);
}

interface CalendarConfig {
  selection: Selection;
  values: string[];
  month?: string;
  locale?: string;
  weekStart?: number;
  weekdayFormat?: WeekdayFormat;
  today?: string;
  min?: string;
  max?: string;
  disabled: DisabledPattern[];
  hideOutsideDays: boolean;
  numberOfMonths: number;
  weekNumbers: boolean;
  defaultView: CalendarViewName;
}

/** Client half of the inline calendar: reads the root config and drives the grid. */
export class Calendar extends FlintHook {
  private view: CalendarView | null = null;
  private config: CalendarConfig | null = null;
  private serverValues: string[] = [];
  private onChange = "";
  private signature = "";

  mounted(): void {
    super.mounted();
    this.readConfig();
    this.serverValues = this.readValues();
    this.mountView(this.serverValues);
  }

  updated(): void {
    this.refreshParts();
    const previousSignature = this.signature;
    this.readConfig();

    const current = this.view;
    const viewElement = this.el.querySelector<HTMLElement>('[data-part="view"]');
    const disconnected =
      !current ||
      !current.getViewElement().isConnected ||
      (viewElement !== null && viewElement !== current.getViewElement()) ||
      previousSignature !== this.signature;

    if (!current || disconnected) {
      const month = current?.getMonth();
      const view = current?.getView();
      const values = current?.getValues() ?? this.serverValues;
      current?.destroy();
      this.mountView(values, month, view);
      return;
    }

    const next = this.readValues();

    if (!sameValues(next, this.serverValues)) {
      this.serverValues = next;
      this.view?.setValues(next);
    }

    if (this.view) this.el.dataset.view = this.view.getView();
  }

  destroyed(): void {
    this.view?.destroy();
    this.view = null;
  }

  private mountView(values: string[], month?: string, view?: CalendarViewName): void {
    if (!this.config) return;

    const element = this.el.querySelector<HTMLElement>('[data-part="view"]');
    if (!element) return;

    this.view = new CalendarView(this.el, {
      ...this.config,
      values,
      month: month ?? this.config.month,
      view: view ?? this.config.defaultView,
      onSelect: (next) => this.handleSelect(next),
    });
  }

  private readConfig(): void {
    this.onChange = this.el.dataset.onChange || "";
    this.config = {
      selection: (this.el.dataset.selection as Selection | undefined) ?? "single",
      values: [],
      month: this.el.dataset.month || undefined,
      locale: this.el.dataset.locale || document.documentElement.lang || undefined,
      weekStart: readWeekStart(this.el.dataset.weekStart),
      weekdayFormat: readWeekdayFormat(this.el.dataset.weekdayFormat),
      today: this.el.dataset.today || undefined,
      min: this.el.dataset.min || undefined,
      max: this.el.dataset.max || undefined,
      disabled: readJson<DisabledPattern[]>(this.el.dataset.disabledDates, []),
      hideOutsideDays: this.el.hasAttribute("data-hide-outside-days"),
      numberOfMonths: readNumber(this.el.dataset.numberOfMonths, 1),
      weekNumbers: this.el.hasAttribute("data-week-numbers"),
      defaultView: (this.el.dataset.view as CalendarViewName | undefined) ?? "day",
    };
    this.signature = JSON.stringify({
      config: this.config,
      days: this.readDaySignature(),
    });
  }

  private readDaySignature(): string {
    return Array.from(this.el.querySelectorAll<HTMLTemplateElement>("template[data-day-content]"))
      .map((template) => `${template.dataset.date}:${template.innerHTML}`)
      .join("|");
  }

  private readValues(): string[] {
    return readValues(this.el.dataset.values);
  }

  private handleSelect(values: string[]): void {
    if (!this.config) return;
    if (this.config.selection === "range" && values.length === 1) return;

    const detail = {
      id: this.el.id,
      selection: this.config.selection,
      values: [...values],
    };

    this.el.dispatchEvent(new CustomEvent(EVENT_CHANGE, { bubbles: true, detail }));

    if (this.onChange) {
      this.pushEvent(this.onChange, detail);
    }
  }
}

function readWeekStart(raw: string | undefined): number | undefined {
  if (raw === undefined || raw === "") return undefined;

  const value = Number(raw);

  return Number.isInteger(value) && value >= 1 && value <= 7 ? value : undefined;
}

function readWeekdayFormat(raw: string | undefined): WeekdayFormat | undefined {
  return raw === "short" || raw === "narrow" || raw === "two_letter" || raw === "long"
    ? raw
    : undefined;
}

function readNumber(raw: string | undefined, fallback: number): number {
  if (raw === undefined || raw === "") return fallback;

  const value = Number(raw);

  return Number.isInteger(value) ? value : fallback;
}
